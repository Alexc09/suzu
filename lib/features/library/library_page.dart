import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/core/widgets/list_skeleton.dart';
import 'package:music_player/core/widgets/tab_page_scaffold.dart';

import '../../shared/song_lists/no_music.dart';
import 'group_tabs.dart';
import 'library_providers.dart';
import 'library_tabs_row.dart';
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

class _LibraryPageState extends ConsumerState<LibraryPage> {
  late LibraryTab _selected = _takeRequest() ?? widget.initialTab;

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
    if (!tabs.contains(_selected)) _selected = LibraryTab.songs;
    return TabPageScaffold(
      title: l10n.navLibrary,
      contentKey: _selected,
      header: LibraryTabsRow(
        names: [for (final tab in tabs) _tabName(l10n, tab)],
        pickedIndex: tabs.indexOf(_selected),
        onPicked: (index) => setState(() => _selected = tabs[index]),
      ),
      slivers: [_tabContent()],
    );
  }

  Widget _tabContent() {
    final hasNoMusic = ref.watch(
      librarySongsProvider.select((songs) => songs.value?.isEmpty ?? false),
    );
    if (hasNoMusic) return const SliverToBoxAdapter(child: NoMusicState());
    switch (_selected) {
      case LibraryTab.songs:
        return const SongsTabSliver();
      case LibraryTab.styles:
        return widget.stylesTab!;
      case LibraryTab.albums || LibraryTab.artists || LibraryTab.folders:
        final groups = ref.watch(libraryGroupsProvider).value;
        // None: the library just got its first songs, and they are not grouped yet.
        if (groups == null || groups.folders.isEmpty) {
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
