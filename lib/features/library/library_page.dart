import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/core/widgets/list_skeleton.dart';
import 'package:music_player/core/widgets/tab_page_scaffold.dart';

import 'group_tabs.dart';
import 'library_providers.dart';
import 'songs_tab.dart';

/// The Library tabs, in order. Styles is an AI part (spec §4.4).
enum LibraryTab { songs, albums, artists, folders, styles }

/// The Library main tab (spec §4.4): the tabs, sticky under the top bar
/// (which holds the title), and the chosen tab's list. [stylesTab] is the
/// Styles tab's sliver from the styles feature (features never import each
/// other, so the app passes it in); without it, or with the AI switched off,
/// the Styles tab is hidden.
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
    return TabPageScaffold(
      title: l10n.navLibrary,
      slivers: [
        TabPagePinnedHeader(
          child: Material(
            type: MaterialType.transparency,
            child: TabBar(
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

  String _tabName(AppLocalizations l10n, LibraryTab tab) => switch (tab) {
    LibraryTab.songs => l10n.libraryTabSongs,
    LibraryTab.albums => l10n.libraryTabAlbums,
    LibraryTab.artists => l10n.libraryTabArtists,
    LibraryTab.folders => l10n.libraryTabFolders,
    LibraryTab.styles => l10n.libraryTabStyles,
  };
}
