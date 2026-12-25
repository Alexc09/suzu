import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import '../../core/delete/delete_songs_seam.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/settings/ai_enabled.dart';
import '../../core/shuffle/shuffle_choice.dart';
import '../../data/music_map/map_kind.dart';
import '../../data/music_map/map_walk.dart';
import '../../data/providers.dart';
import '../../data/queries/library_song.dart';
import '../../data/smart_playlist_providers.dart';
import '../../features/export/export_choice_sheet.dart';
import '../../features/export/export_sources.dart';
import '../../features/home/home_library_links.dart';
import '../../features/library/library_groups.dart';
import '../../features/library/library_page.dart' show LibraryTab, libraryTabRequestProvider;
import '../../features/library/library_seams.dart';
import '../../features/library/progression_songs_page.dart';
import '../../features/library/song_list_page.dart';
import '../../features/library_scan/library_scan_view_model.dart';
import '../../features/mixes/mix_wording.dart';
import '../../features/mixes/mixes_view_model.dart';
import '../../features/mixes/sound_mix_page.dart';
import '../../features/music_map/home_card/music_map_home_card.dart';
import '../../features/music_map/map_kind_names.dart';
import '../../features/music_map/music_map_host.dart';
import '../../features/music_map/music_map_provider.dart';
import '../../features/now_playing/now_playing_menu_seams.dart';
import '../../features/now_playing/song_info_seams.dart';
import '../../features/player_bar/player_bar.dart';
import '../../features/playlists/add_to_playlist_sheet.dart';
import '../../features/playlists/playlist_routes.dart';
import '../../features/playlists/playlists_actions.dart';
import '../../features/playlists/smart/smart_navigation.dart';
import '../../features/search/search_actions.dart';
import '../../features/tag_fixes/tag_fix_flow.dart';
import '../../features/settings/all_chords/all_chords_sheet.dart';
import '../../features/settings/analysis_settings_view_model.dart';
import '../../features/settings/app_settings.dart';
import '../../features/settings/app_settings_view_model.dart';
import '../../features/settings/backup/backup_view_model.dart';
import '../../features/stats/stats_seams.dart';
import '../../features/styles/label_page.dart';
import '../../features/styles/styles_providers.dart';
import '../../features/styles/styles_state.dart';
import '../../features/tag_editor/tag_editor_page.dart';
import '../../features/tag_editor/tag_editor_seams.dart';
import '../../features/tag_editor/tag_editor_view_model.dart';
import '../../features/trim_song/trim_song_page.dart';
import '../../platform/models/player_state.dart';
import '../../platform/providers.dart';
import '../../shared/progressions/open_progressions.dart';
import '../rescue/song_rescue_flow.dart';
import '../trim/song_trim_steps.dart';
import '../delete/delete_flow.dart';
import '../shell/list_over_shell.dart';
import '../shell/main_tab.dart';
import 'app_navigation.dart';
import 'lyrics_wiring.dart';
import 'player_wiring.dart';
import 'playing_file_release.dart';
import 'shuffle_wiring.dart';
import 'song_file_menu_wiring.dart';
import 'song_file_wiring.dart';
import 'walk_playlist.dart';
import '../../core/shuffle/list_source.dart';

/// Plays [songIds] as a list named by the page's own list name ("Playing from" an album, a
/// playlist or a label page), else by [defaultName] (the screen's name: Library, Search).
void Function(
  List<int> songIds, {
  int startIndex,
  String? listName,
  ListSource? source,
  int? listId,
  String? listKey,
})
_playAs(Ref ref, String Function(AppLocalizations l10n) defaultName) =>
    (songIds, {startIndex = 0, listName, source, listId, listKey}) {
      final l10n = appL10nOf(ref.read(rootNavigatorKeyProvider));
      ref
          .read(playerControllerProvider.notifier)
          .playSongs(
            songIds,
            listName: listName ?? defaultName(l10n),
            startIndex: startIndex,
            source: source ?? ListSource.other,
            listId: listId,
            listKey: listKey,
          );
    };

/// A page's Shuffle button for [songIds]: named by the page's own list name, else by
/// [defaultName] (the screen's name), or "Whole library" when the list holds every song.
ShuffleSongsCallback _shuffleAs(Ref ref, String Function(AppLocalizations l10n) defaultName) =>
    (
      context,
      songIds, {
      String? listName,
      bool isWholeLibrary = false,
      bool withOptions = false,
      ListSource? source,
      int? listId,
      String? listKey,
    }) {
      final l10n = AppLocalizations.of(context);
      return ref
          .read(shuffleFlowProvider)
          .shuffleList(
            context,
            songIds,
            listName: isWholeLibrary
                ? l10n.shuffleScopeWholeLibrary
                : listName ?? defaultName(l10n),
            isWholeLibrary: isWholeLibrary,
            withOptions: withOptions,
            source: source ?? ListSource.other,
            listId: listId,
            listKey: listKey,
          );
    };

Future<void> _addToPlaylist(Ref ref, BuildContext context, List<int> songIds) async {
  if (songIds.isEmpty) return;
  final songs = await ref.read(libraryRepositoryProvider).songsByIds([songIds.first]);
  if (songs.isEmpty || !context.mounted) return;
  await showAddToPlaylistSheet(context, songId: songs.single.id, songTitle: songs.single.title);
}

Future<void> _goToSongGroup(Ref ref, BuildContext context, int songId, SongListKind kind) async {
  final songs = await ref.read(libraryRepositoryProvider).songsByIds([songId]);
  if (songs.isEmpty || !context.mounted) return;
  final song = songs.single;
  await openSongGroup(context, kind, kind == SongListKind.album ? song.album : song.artist);
}

Future<void> _openTagEditor(BuildContext context, List<int> songIds, {String? listName}) =>
    openTagEditorOn(
      Navigator.of(context, rootNavigator: true),
      ProviderScope.containerOf(context, listen: false).read(songRescueFlowProvider),
      TagEditorRequest(songIds, listName: listName),
    );

/// Opens the tag editor on the app's [navigator], over the mini player and the bottom bar (design
/// `.opage`). A song the app's end broke is put back first, so its tags are read from a whole file.
Future<void> openTagEditorOn(
  NavigatorState navigator,
  SongRescueFlow rescue,
  TagEditorRequest request,
) async {
  if (request.songIds.isEmpty) return;
  if (!await rescue.askBefore(request.songIds) || !navigator.mounted) return;
  await navigator.push(MaterialPageRoute<void>(builder: (_) => TagEditorPage(request: request)));
}

/// Over the whole screen, as in the design: without the mini player and the bottom bar.
Future<void> _openTrimSong(BuildContext context, int songId) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final rescue = ProviderScope.containerOf(context, listen: false).read(songRescueFlowProvider);
  if (!await rescue.askBefore([songId]) || !navigator.mounted) return;
  await navigator.push(MaterialPageRoute<void>(builder: (_) => TrimSongPage(songId: songId)));
}

/// Fills the Library, Styles, Playlists, Search, tag editor, Trim song and Delete from phone
/// seams.
List<Override> featureActionOverrides() => [
  trimSongSeamsOverride(),
  ...songFileOverrides(),
  songFileMenuOverride(),
  deleteSongsProvider.overrideWith(
    (ref) =>
        (context, songIds, {place}) =>
            ref.read(deleteFlowProvider).delete(context, songIds, place: place),
  ),
  statsPlaySongsProvider.overrideWith(
    (ref) =>
        (songIds, {required listName, startIndex = 0, source = ListSource.other}) => ref
            .read(playerControllerProvider.notifier)
            .playSongs(songIds, listName: listName, startIndex: startIndex, source: source),
  ),
  librarySongActionsProvider.overrideWith(
    (ref) => LibrarySongActions(
      playSongs: _playAs(ref, (l10n) => l10n.navLibrary),
      shuffleSongs: _shuffleAs(ref, (l10n) => l10n.navLibrary),
      playNext: (ids) => queueSongsWithSnackBar(ref, ids, isPlayNext: true),
      addToEndOfQueue: (ids) => queueSongsWithSnackBar(ref, ids, isPlayNext: false),
      addToPlaylist: (context, ids) => _addToPlaylist(ref, context, ids),
      editTags: _openTagEditor,
      trimSong: _openTrimSong,
    ),
  ),
  // Over the page "Chord progressions", which Back returns to.
  openProgressionSongsProvider.overrideWithValue(
    (context, id) => unawaited(
      Navigator.of(
        context,
        rootNavigator: true,
      ).push(ListOverShellRoute(progressionSongsRoute(id))),
    ),
  ),
  openAllChordsSheetProvider.overrideWithValue(
    (context, ref) => unawaited(showAllChordsSheet(context, ref)),
  ),
  tagEditorSeamsProvider.overrideWith(
    (ref) => TagEditorSeams(
      chooseBackupFolder: () => ref.read(backupViewModelProvider.notifier).chooseFolder(),
      showNewTags: ref.read(playingFileReleaseProvider).showNewTags,
    ),
  ),
  showNewFactsInQueueProvider.overrideWith(
    (ref) => ref.read(playingFileReleaseProvider).showNewFactsAfterScan,
  ),
  stylesSongActionsProvider.overrideWith(
    (ref) => StylesSongActions(
      playSongs: _playAs(ref, (l10n) => l10n.navLibrary),
      shuffleSongs: _shuffleAs(ref, (l10n) => l10n.navLibrary),
      playNext: (ids) => queueSongsWithSnackBar(ref, ids, isPlayNext: true),
      addToEndOfQueue: (ids) => queueSongsWithSnackBar(ref, ids, isPlayNext: false),
      addToPlaylist: (context, ids) => _addToPlaylist(ref, context, ids),
      openAlbum: (context, album) => openSongGroup(context, SongListKind.album, album),
      openArtist: (context, artist) => openSongGroup(context, SongListKind.artist, artist),
      editTags: _openTagEditor,
      trimSong: _openTrimSong,
      isUnknownAlbum: isUnknownAlbum,
      isUnknownArtist: isUnknownArtist,
    ),
  ),
  playlistsActionsProvider.overrideWith(
    (ref) => PlaylistsActions(
      onPlaySongs: _playAs(ref, (l10n) => l10n.navPlaylists),
      onShuffleSongs: _shuffleAs(ref, (l10n) => l10n.navPlaylists),
      onPlayNext: (ids) => queueSongsWithSnackBar(ref, ids, isPlayNext: true),
      onAddToEnd: (ids) => queueSongsWithSnackBar(ref, ids, isPlayNext: false),
      onExportPlaylist: (context, id) => showExportSheet(context, ExportOnePlaylist(id)),
      onExportSmartPlaylist: (context, id) => showExportSheet(context, ExportSmartPlaylist(id)),
      onExportFavourites: (context) => showExportSheet(
        context,
        ExportFavourites(AppLocalizations.of(context).playlistsFavourites),
      ),
      onExportAllPlaylists: (context) => showExportSheet(context, const ExportAllPlaylists()),
      onGoToSongs: (context) => ref.read(currentTabProvider.notifier).select(MainTab.library),
      onGoToAlbum: (context, songId) => _goToSongGroup(ref, context, songId, SongListKind.album),
      onGoToArtist: (context, songId) => _goToSongGroup(ref, context, songId, SongListKind.artist),
      onEditTags: _openTagEditor,
      onTrimSong: _openTrimSong,
    ),
  ),
  searchActionsProvider.overrideWith(
    (ref) => SearchActions(
      onPlaySongs: (ids, {startIndex = 0, listName}) => _playAs(ref, (l10n) => l10n.navSearch)(
        ids,
        startIndex: startIndex,
        listName: listName,
        source: ListSource.search,
      ),
      onPlayNext: (ids) => queueSongsWithSnackBar(ref, ids, isPlayNext: true),
      onAddToEnd: (ids) => queueSongsWithSnackBar(ref, ids, isPlayNext: false),
      onAddToPlaylist: (context, ids) => _addToPlaylist(ref, context, ids),
      onEditTags: _openTagEditor,
      onTrimSong: _openTrimSong,
      onPlayFromLyricLine: (songId, startMs) => playFromLyricLine(
        ref,
        songId,
        startMs,
        listName: appL10nOf(ref.read(rootNavigatorKeyProvider)).navSearch,
      ),
      onOpenArtist: (context, artist) => openSongGroup(context, SongListKind.artist, artist),
      onOpenAlbum: (context, albumId, album) => openSongGroup(context, SongListKind.album, album),
      isUnknownAlbum: isUnknownAlbum,
      isUnknownArtist: isUnknownArtist,
      onOpenPlaylist: (context, playlistId) => openPlaylistPage(context, playlistId),
      onOpenFavourites: openFavouritesPage,
      onOpenLabel: (context, kind, label) => openLabelPage(context, LabelKey(kind, label)),
      loadSoundMixes: () async {
        final l10n = appL10nOf(ref.read(rootNavigatorKeyProvider));
        final mixes = await readMixesOnce(ref);
        return [
          for (final m in mixes.all)
            SearchListEntry(
              id: '${m.mixIndex}',
              name: m.fullTitle(l10n),
              songCount: m.songIds.length,
            ),
        ];
      },
      onOpenSoundMix: (context, mixId) {
        final index = int.tryParse(mixId);
        if (index == null) return;
        Navigator.of(context).push(soundMixRoute(index));
      },
      loadSmartPlaylists: () async {
        // Listened to while it loads: a provider nobody listens to pauses, so if the songs changed
        // during the load a plain read's future would never complete.
        final whileLoading = ref.listen(smartPlaylistSongsProvider.future, (_, _) {});
        final List<SmartPlaylistSongs> smart;
        try {
          smart = await whileLoading.read();
        } finally {
          whileLoading.close();
        }
        final isAiOn = ref.read(aiEnabledProvider);
        return [
          for (final s in smart)
            if (s.playlist.worksWith(isAiOn: isAiOn))
              SearchListEntry(
                id: '${s.playlist.id}',
                name: s.playlist.name,
                songCount: s.songCount,
              ),
        ];
      },
      onOpenSmartPlaylist: (context, id) {
        final playlistId = int.tryParse(id);
        if (playlistId != null) openSmartPlaylistPage(context, playlistId);
      },
    ),
  ),
  homeLibraryLinksProvider.overrideWith((ref) => _AppHomeLibraryLinks(ref)),
  musicMapHostProvider.overrideWith((ref) => _AppMusicMapHost(ref)),
  songInfoSeamsProvider.overrideWith(
    (ref) => SongInfoSeams(
      undoTagFix: (context, songId, field) =>
          backToTagAiGuess(context, songId: songId, field: field),
    ),
  ),
  nowPlayingMenuSeamsProvider.overrideWith(
    (ref) => NowPlayingMenuSeams(
      openTagEditor: (context, songId) => _openTagEditor(context, [songId]),
      openTrimSong: _openTrimSong,
      openAddToPlaylist: (context, songId) => _addToPlaylist(ref, context, [songId]),
    ),
  ),
];

/// Home's "Your library": Favourites opens its page, Folders shows Library › Folders, and the card
/// under them opens the music map.
class _AppHomeLibraryLinks implements HomeLibraryLinks {
  const _AppHomeLibraryLinks(this._ref);

  final Ref _ref;

  @override
  void openFavourites(BuildContext context) => openFavouritesPage(context);

  @override
  void openFolders(BuildContext context) {
    _ref.read(libraryTabRequestProvider.notifier).request(LibraryTab.folders);
    _ref.read(currentTabProvider.notifier).select(MainTab.library);
  }

  @override
  Widget musicMapCard({required bool hasAnalysedSongs}) =>
      MusicMapHomeCard(hasAnalysedSongs: hasAnalysedSongs);
}

/// Whether a song comes after the one that plays.
final _hasNextSongProvider = StreamProvider.autoDispose<bool>((ref) async* {
  final player = ref.watch(playerServiceProvider);
  bool hasNext(PlayerState state) => state.currentIndex + 1 < state.queueSongIds.length;
  yield hasNext(player.state);
  yield* player.states.map(hasNext);
});

class _AppMusicMapHost implements MusicMapHost {
  const _AppMusicMapHost(this._ref);

  final Ref _ref;

  @override
  Future<void> turnOnAnalysis() async {
    final analysis = _ref.read(analysisSettingsProvider.notifier);
    await analysis.setAiEnabled(true);
    // "Not now" keeps the analysis off when the AI features go on, but this button promises it.
    if (_ref.read(appSettingsProvider).analysisStart == AnalysisStart.notNow) {
      await analysis.start();
    }
  }

  @override
  void playKind(MapKind kind, List<int> songIds, {int startIndex = 0}) {
    final l10n = appL10nOf(_ref.read(rootNavigatorKeyProvider));
    unawaited(
      _ref
          .read(playerControllerProvider.notifier)
          .playSongs(
            songIds,
            listName: l10n.mapKindPlayingFrom(mapKindName(l10n, kind)),
            startIndex: startIndex,
            source: ListSource.mapKind,
            listKey: kind.name,
          ),
    );
  }

  @override
  void playSong(MapKind kind, int songId) {
    final l10n = appL10nOf(_ref.read(rootNavigatorKeyProvider));
    unawaited(
      _ref
          .read(playerControllerProvider.notifier)
          .playSongThen(
            songId,
            () => _songsLike(songId),
            listName: l10n.mapKindPlayingFrom(mapKindName(l10n, kind)),
            source: ListSource.mapKind,
            listKey: kind.name,
          ),
    );
  }

  @override
  bool songsLikeItFollow(WidgetRef ref, MapKind kind, int songId) {
    final session = ref.watch(playerControllerProvider);
    return session.source == ListSource.mapKind &&
        session.listKey == kind.name &&
        session.listSongIds.firstOrNull == songId &&
        // The whole neighbourhood has the same key, and may start with this song.
        !listEquals(session.listSongIds, [
          for (final (:song, plays: _) in ref.watch(mapSongsOfKindProvider(kind))) song.id,
        ]) &&
        (ref.watch(_hasNextSongProvider).value ?? false);
  }

  @override
  void playWalk(MapWalk walk, {int startIndex = 0}) {
    final l10n = appL10nOf(_ref.read(rootNavigatorKeyProvider));
    unawaited(
      _ref
          .read(playerControllerProvider.notifier)
          .playSongs(
            walk.songIds,
            listName: l10n.mapWalkPlayingFrom,
            startIndex: startIndex,
            source: ListSource.mapWalk,
            listKey: walk.listKey,
          ),
    );
  }

  @override
  List<int>? songIdsOfPlayingWalk(String listKey) {
    final session = _ref.read(playerControllerProvider);
    final isPlaying = session.source == ListSource.mapWalk && session.listKey == listKey;
    return isPlaying ? session.listSongIds : null;
  }

  @override
  Future<void> saveWalkAsPlaylist(BuildContext context, MapWalk walk) =>
      saveWalkAsNewPlaylist(context, _ref, walk);

  /// The songs that follow [songId]. Long mixes are left out.
  Future<List<int>> _songsLike(int songId) async {
    final longMixIds = await _ref.read(songFactsRepositoryProvider).mixSongIds();
    return _ref
        .read(soundRepositoryProvider)
        .moreLikeThisQueue(
          songId,
          _ref.read(tuningProvider).moreLikeThis.mapSongCount - 1,
          excluding: longMixIds,
        );
  }

  @override
  void playNotOnMap(List<int> songIds, {required int startIndex, required bool hasFailed}) {
    final l10n = appL10nOf(_ref.read(rootNavigatorKeyProvider));
    unawaited(
      _ref
          .read(playerControllerProvider.notifier)
          .playSongs(
            songIds,
            listName: l10n.mapKindPlayingFrom(hasFailed ? l10n.mapListFailed : l10n.mapListNotYet),
            startIndex: startIndex,
          ),
    );
  }

  @override
  void togglePlaying() {
    final player = _ref.read(playerServiceProvider);
    unawaited(player.state.isPlaying ? player.pause() : player.play());
  }

  @override
  void showSongMenu(BuildContext rowContext, WidgetRef ref, LibrarySong song) =>
      unawaited(showLibrarySongMenu(rowContext, ref, song));
}
