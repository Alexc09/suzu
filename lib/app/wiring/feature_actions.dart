import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import '../../core/delete/delete_songs_seam.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/shuffle/shuffle_choice.dart';
import '../../data/providers.dart';
import '../../features/export/export_sheet.dart';
import '../../features/export/export_sources.dart';
import '../../features/library/library_groups.dart';
import '../../features/library/library_seams.dart';
import '../../features/library/song_list_page.dart';
import '../../features/player_bar/player_bar.dart';
import '../../features/playlists/add_to_playlist_sheet.dart';
import '../../features/playlists/favourites_page.dart';
import '../../features/playlists/playlists_actions.dart';
import '../../features/playlists/playlists_page.dart';
import '../../features/search/search_actions.dart';
import '../../features/settings/backup/backup_view_model.dart';
import '../../features/stats/stats_seams.dart';
import '../../features/styles/label_page.dart';
import '../../features/styles/styles_providers.dart';
import '../../features/styles/styles_state.dart';
import '../../features/tag_editor/tag_editor_page.dart';
import '../../features/tag_editor/tag_editor_seams.dart';
import '../../features/tag_editor/tag_editor_view_model.dart';
import '../delete/delete_flow.dart';
import '../shell/main_tab.dart';
import 'app_navigation.dart';
import 'lyrics_wiring.dart';
import 'player_wiring.dart';
import 'shuffle_wiring.dart';

/// Plays [songIds] as a list named by the page's own list name ("Playing from" an album, a
/// playlist or a label page), else by [defaultName] (the screen's name: Library, Search).
void Function(List<int> songIds, {int startIndex, String? listName}) _playAs(
  Ref ref,
  String Function(AppLocalizations l10n) defaultName,
) => (songIds, {startIndex = 0, listName}) {
  final l10n = appL10nOf(ref.read(rootNavigatorKeyProvider));
  ref
      .read(playerControllerProvider.notifier)
      .playSongs(songIds, listName: listName ?? defaultName(l10n), startIndex: startIndex);
};

/// A page's Shuffle button for [songIds]: named by the page's own list name, else by
/// [defaultName] (the screen's name), or "Whole library" when the list holds every song.
ShuffleSongsCallback _shuffleAs(Ref ref, String Function(AppLocalizations l10n) defaultName) =>
    (context, songIds, {String? listName, bool isWholeLibrary = false, bool withOptions = false}) {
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

void _openTagEditor(BuildContext context, List<int> songIds, {String? listName}) {
  if (songIds.isEmpty) return;
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => TagEditorPage(request: TagEditorRequest(songIds, listName: listName)),
    ),
  );
}

/// Fills the Library, Styles, Playlists, Search, tag editor and Delete from phone seams.
List<Override> featureActionOverrides() => [
  deleteSongsProvider.overrideWith(
    (ref) =>
        (context, songIds, {place}) =>
            ref.read(deleteFlowProvider).delete(context, songIds, place: place),
  ),
  statsPlaySongsProvider.overrideWith(
    (ref) =>
        (songIds, {required listName, startIndex = 0}) => ref
            .read(playerControllerProvider.notifier)
            .playSongs(songIds, listName: listName, startIndex: startIndex),
  ),
  librarySongActionsProvider.overrideWith(
    (ref) => LibrarySongActions(
      playSongs: _playAs(ref, (l10n) => l10n.navLibrary),
      shuffleSongs: _shuffleAs(ref, (l10n) => l10n.navLibrary),
      playNext: (ids) => queueSongsWithSnackBar(ref, ids, isPlayNext: true),
      addToEndOfQueue: (ids) => queueSongsWithSnackBar(ref, ids, isPlayNext: false),
      addToPlaylist: (context, ids) => _addToPlaylist(ref, context, ids),
      editTags: _openTagEditor,
    ),
  ),
  tagEditorSeamsProvider.overrideWith(
    (ref) => TagEditorSeams(
      chooseBackupFolder: () => ref.read(backupViewModelProvider.notifier).chooseFolder(),
    ),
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
      onExportFavourites: (context) => showExportSheet(
        context,
        ExportFavourites(AppLocalizations.of(context).playlistsFavourites),
      ),
      onExportAllPlaylists: (context) => showExportSheet(context, const ExportAllPlaylists()),
      onGoToSongs: (context) => ref.read(currentTabProvider.notifier).select(MainTab.library),
      onGoToAlbum: (context, songId) => _goToSongGroup(ref, context, songId, SongListKind.album),
      onGoToArtist: (context, songId) => _goToSongGroup(ref, context, songId, SongListKind.artist),
      onEditTags: _openTagEditor,
    ),
  ),
  searchActionsProvider.overrideWith(
    (ref) => SearchActions(
      onPlaySongs: _playAs(ref, (l10n) => l10n.navSearch),
      onPlayNext: (ids) => queueSongsWithSnackBar(ref, ids, isPlayNext: true),
      onAddToEnd: (ids) => queueSongsWithSnackBar(ref, ids, isPlayNext: false),
      onAddToPlaylist: (context, ids) => _addToPlaylist(ref, context, ids),
      onEditTags: _openTagEditor,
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
      onOpenFavourites: (context) => Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const FavouritesPage())),
      onOpenLabel: (context, kind, label) => openLabelPage(context, LabelKey(kind, label)),
    ),
  ),
];
