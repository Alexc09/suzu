import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/list_skeleton.dart';
import 'package:music_player/core/widgets/tab_page_scaffold.dart';

import 'group_tabs.dart';
import 'library_providers.dart';
import 'songs_tab.dart';

/// The Library tabs, in order. Styles is an AI part (spec §4.4).
enum LibraryTab { songs, albums, artists, folders, styles }

/// The Library main tab (spec §4.4): large title, sticky tabs, and the
/// chosen tab's list. [stylesTab] is the Styles tab's sliver from the styles
/// feature (features never import each other, so the app passes it in);
/// without it, or with the AI switched off, the Styles tab is hidden.
class LibraryPage extends ConsumerStatefulWidget {
  const LibraryPage({
    super.key,
    this.stylesTab,
    this.initialTab = LibraryTab.songs,
  });

  final Widget? stylesTab;

  /// Home's Folders tile opens the Library on the Folders tab.
  final LibraryTab initialTab;

  @override
  ConsumerState<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends ConsumerState<LibraryPage>
    with TickerProviderStateMixin {
  late LibraryTab _selected = widget.initialTab;
  TabController? _controller;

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
        TabController(
          length: tabs.length,
          initialIndex: tabs.indexOf(_selected),
          vsync: this,
        )..addListener(() {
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
    final showsStyles =
        widget.stylesTab != null && ref.watch(aiEnabledProvider);
    final tabs = _visibleTabs(showsStyles);
    final controller = _controllerFor(tabs);
    final topBarHeight =
        MediaQuery.paddingOf(context).top + AppSizes.topBarHeight;
    return TabPageScaffold(
      title: l10n.navLibrary,
      slivers: [
        SliverPersistentHeader(
          pinned: true,
          delegate: _TitleAndTabsHeader(
            title: l10n.navLibrary,
            titleHeight: _largeTitleHeight(context),
            topBarHeight: topBarHeight,
            tabBar: TabBar(
              controller: controller,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: [for (final tab in tabs) Tab(text: _tabName(l10n, tab))],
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

  /// [LargePageTitle]'s height at the current text size (Figtree 39 dp line,
  /// 8 above, 20 below).
  double _largeTitleHeight(BuildContext context) {
    final style = Theme.of(context).textTheme.displaySmall;
    final lineHeight = (style?.fontSize ?? 0) * (style?.height ?? 1);
    return MediaQuery.textScalerOf(context).scale(lineHeight) +
        _titleVerticalPadding;
  }

  String _tabName(AppLocalizations l10n, LibraryTab tab) => switch (tab) {
    LibraryTab.songs => l10n.libraryTabSongs,
    LibraryTab.albums => l10n.libraryTabAlbums,
    LibraryTab.artists => l10n.libraryTabArtists,
    LibraryTab.folders => l10n.libraryTabFolders,
    LibraryTab.styles => l10n.libraryTabStyles,
  };
}

const double _titleVerticalPadding = 28;
const double _tabBarHeight = 48;

/// The large title with the tabs under it. The page's top bar covers the
/// top of the scroll view, so the header keeps the top bar's height above
/// the tabs once the title has scrolled away: the tabs then stay right under
/// the top bar (spec §2 "Library tabs": sticky under the top bar).
class _TitleAndTabsHeader extends SliverPersistentHeaderDelegate {
  _TitleAndTabsHeader({
    required this.title,
    required this.titleHeight,
    required this.topBarHeight,
    required this.tabBar,
  });

  final String title;
  final double titleHeight;
  final double topBarHeight;
  final TabBar tabBar;

  @override
  double get maxExtent => math.max(titleHeight, topBarHeight) + _tabBarHeight;

  @override
  double get minExtent => topBarHeight + _tabBarHeight;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final colors = context.colors;
    final isPinned = shrinkOffset >= maxExtent - minExtent;
    return ColoredBox(
      color: colors.surface,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Flexible(
            child: ClipRect(
              child: OverflowBox(
                alignment: Alignment.bottomLeft,
                maxHeight: titleHeight,
                child: Align(
                  alignment: AlignmentDirectional.bottomStart,
                  child: LargePageTitle(title),
                ),
              ),
            ),
          ),
          Material(
            color: isPinned ? colors.surfaceContainer : colors.surface,
            child: SizedBox(height: _tabBarHeight, child: tabBar),
          ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(_TitleAndTabsHeader oldDelegate) =>
      oldDelegate.title != title ||
      oldDelegate.titleHeight != titleHeight ||
      oldDelegate.topBarHeight != topBarHeight ||
      oldDelegate.tabBar.controller != tabBar.controller ||
      oldDelegate.tabBar.tabs.length != tabBar.tabs.length;
}
