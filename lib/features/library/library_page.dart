import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/theme/app_typography.dart';
import 'package:music_player/core/widgets/list_skeleton.dart';
import 'package:music_player/core/widgets/tab_page_scaffold.dart';

import 'group_tabs.dart';
import 'library_providers.dart';
import 'songs_tab.dart';

/// The Library tabs, in order. Styles is an AI part (spec §4.4).
enum LibraryTab { songs, albums, artists, folders, styles }

/// Asks the Library page to show [LibraryTab] (Home's Folders tile). The page takes the request
/// when it shows or builds, then clears it.
final libraryTabRequestProvider = NotifierProvider<LibraryTabRequest, LibraryTab?>(
  LibraryTabRequest.new,
);

class LibraryTabRequest extends Notifier<LibraryTab?> {
  @override
  LibraryTab? build() => null;

  void request(LibraryTab tab) => state = tab;

  void clear() => state = null;
}

/// Space each side of a Library tab name: Material's usual, and the least it shrinks to.
const double _tabSidePaddingDefault = 16;
const double _minTabSidePadding = 4;

/// The tab row (design tonal-app.css `.tabs-scroll`, `.tab`, `.tab-line`): 8 dp before the first
/// tab, 48 dp tabs over a 1 dp line, and an underline 4 dp wider than the name on each side.
const double _tabRowStartInset = AppSpacing.sm;
const double _tabHeight = 48;
const double _tabLineHeight = 1;
const double _tabUnderlineOverhang = 4;

/// The Library main tab (spec §4.4): the tabs, sticky under the top bar
/// (which holds the title), and the chosen tab's list. [stylesTab] is the
/// Styles tab's sliver from the styles feature (features never import each
/// other, so the app passes it in); without it, or with the AI switched off,
/// the Styles tab is hidden.
class LibraryPage extends ConsumerStatefulWidget {
  const LibraryPage({super.key, this.stylesTab, this.initialTab = LibraryTab.songs});

  final Widget? stylesTab;

  /// Home's Folders tile opens the Library on the Folders tab.
  final LibraryTab initialTab;

  @override
  ConsumerState<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends ConsumerState<LibraryPage> with TickerProviderStateMixin {
  late LibraryTab _selected = _takeRequest() ?? widget.initialTab;
  TabController? _controller;

  LibraryTab? _takeRequest() {
    final tab = ref.read(libraryTabRequestProvider);
    if (tab != null) {
      // Cleared after this build: a provider may not change while widgets build.
      Future.microtask(() {
        if (mounted) ref.read(libraryTabRequestProvider.notifier).clear();
      });
    }
    return tab;
  }

  List<LibraryTab> _visibleTabs(bool showsStyles) => [
    for (final tab in LibraryTab.values)
      if (tab != LibraryTab.styles || showsStyles) tab,
  ];

  TabController _controllerFor(List<LibraryTab> tabs) {
    if (!tabs.contains(_selected)) _selected = LibraryTab.songs;
    final current = _controller;
    if (current != null && current.length == tabs.length) {
      if (current.index != tabs.indexOf(_selected)) {
        current.index = tabs.indexOf(_selected);
      }
      return current;
    }
    current?.dispose();
    final controller =
        TabController(length: tabs.length, initialIndex: tabs.indexOf(_selected), vsync: this)
          ..addListener(() {
            final picked = tabs[_controller!.index];
            if (picked != _selected) setState(() => _selected = picked);
          });
    return _controller = controller;
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // A request that comes while the page is already showing.
    ref.listen(libraryTabRequestProvider, (_, tab) {
      if (tab == null) return;
      setState(() => _selected = tab);
      ref.read(libraryTabRequestProvider.notifier).clear();
    });
    final showsStyles = widget.stylesTab != null && ref.watch(aiEnabledProvider);
    final tabs = _visibleTabs(showsStyles);
    final controller = _controllerFor(tabs);
    return TabPageScaffold(
      title: l10n.navLibrary,
      slivers: [
        TabPagePinnedHeader(
          child: Material(
            type: MaterialType.transparency,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final names = [for (final tab in tabs) _tabName(l10n, tab)];
                final colors = context.colors;
                final nameStyle = Theme.of(context).textTheme.bodyMedium;
                final selectedStyle = nameStyle?.copyWith(fontWeight: AppFontWeights.semiBoldPlus);
                return TabBar(
                  controller: controller,
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  padding: const EdgeInsetsDirectional.only(start: _tabRowStartInset),
                  labelPadding: EdgeInsets.symmetric(
                    horizontal: _tabSidePadding(
                      context,
                      names,
                      constraints.maxWidth - _tabRowStartInset,
                      selectedStyle,
                    ),
                  ),
                  labelStyle: selectedStyle,
                  unselectedLabelStyle: nameStyle?.copyWith(fontWeight: FontWeight.w500),
                  labelColor: colors.onSurface,
                  unselectedLabelColor: colors.onSurfaceVariant,
                  // The 1 dp under the 48 dp tabs holds the line under the row.
                  indicatorWeight: _tabLineHeight,
                  dividerHeight: _tabLineHeight,
                  indicatorPadding: const EdgeInsets.symmetric(horizontal: -_tabUnderlineOverhang),
                  tabs: [for (final name in names) Tab(text: name, height: _tabHeight)],
                );
              },
            ),
          ),
        ),
        _tabContent(),
      ],
    );
  }

  Widget _tabContent() {
    switch (_selected) {
      case LibraryTab.songs:
        return const SongsTabSliver();
      case LibraryTab.styles:
        return widget.stylesTab!;
      case LibraryTab.albums || LibraryTab.artists || LibraryTab.folders:
        final groups = ref.watch(libraryGroupsProvider).value;
        if (groups == null) {
          return const SliverToBoxAdapter(child: ListSkeleton());
        }
        return switch (_selected) {
          LibraryTab.albums => AlbumsTabSliver(albums: groups.albums),
          LibraryTab.artists => ArtistsTabSliver(artists: groups.artists),
          _ => FoldersTabSliver(
            folders: groups.folders,
            songCount: ref.watch(librarySongsProvider).value?.length ?? 0,
          ),
        };
    }
  }

  /// The space each side of a tab name: the usual 16 dp when the tabs fit, less with large text
  /// so all five still fit and none is cut mid-word (review R2-G04), down to 4 dp. Past that
  /// (about 160% text) the row scrolls.
  double _tabSidePadding(BuildContext context, List<String> names, double width, TextStyle? style) {
    final textScaler = MediaQuery.textScalerOf(context);
    var textWidth = 0.0;
    for (final name in names) {
      final painter = TextPainter(
        text: TextSpan(text: name, style: style),
        textDirection: Directionality.of(context),
        textScaler: textScaler,
      )..layout();
      textWidth += painter.width;
      painter.dispose();
    }
    final fitting = (width - textWidth) / (2 * names.length);
    return fitting.clamp(_minTabSidePadding, _tabSidePaddingDefault).floorToDouble();
  }

  String _tabName(AppLocalizations l10n, LibraryTab tab) => switch (tab) {
    LibraryTab.songs => l10n.libraryTabSongs,
    LibraryTab.albums => l10n.libraryTabAlbums,
    LibraryTab.artists => l10n.libraryTabArtists,
    LibraryTab.folders => l10n.libraryTabFolders,
    LibraryTab.styles => l10n.libraryTabStyles,
  };
}
