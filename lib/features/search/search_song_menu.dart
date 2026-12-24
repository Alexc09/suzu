import 'package:flutter/widgets.dart';

import '../../core/delete/delete_songs_seam.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/song_file/song_file_menu.dart';
import '../../core/song_file/song_file_seam.dart';
import '../../core/theme/app_icons.dart';
import '../../core/widgets/app_menu.dart';
import 'search_actions.dart';
import 'search_engine.dart';

/// A song result's ⋮ menu: the same items in the same order as the Library song menu (review
/// R2-F08): Play next · Add to end of queue · Add to playlist… · Go to album (if known) · Go to
/// artist (if known) · Edit tags · Delete from phone. Items whose [actions] callback is not
/// wired are left out. [pageContext] runs the actions, because the result row may be gone by
/// the time an item is picked. Search is not a song list, so a delete has no place: its Undo
/// floats.
List<AppMenuItem> searchSongMenuItems({
  required BuildContext pageContext,
  required SearchActions actions,
  required DeleteSongs deleteSongs,
  required OpenSongFile? openSongFile,
  required SearchSong song,
}) {
  final l10n = AppLocalizations.of(pageContext);
  final songIds = [song.id];
  final playNext = actions.onPlayNext;
  final addToEnd = actions.onAddToEnd;
  final addToPlaylist = actions.onAddToPlaylist;
  final openAlbum = actions.onOpenAlbum;
  final openArtist = actions.onOpenArtist;
  final editTags = actions.onEditTags;
  final trimSong = actions.onTrimSong;
  return [
    if (playNext != null)
      AppMenuItem(
        icon: AppIcons.playlistPlay,
        label: l10n.libraryPlayNext,
        onSelected: () => playNext(songIds),
      ),
    if (addToEnd != null)
      AppMenuItem(
        icon: AppIcons.queueMusic,
        label: l10n.libraryAddToEndOfQueue,
        onSelected: () => addToEnd(songIds),
      ),
    if (addToPlaylist != null)
      AppMenuItem(
        icon: AppIcons.playlistAdd,
        label: l10n.libraryAddToPlaylist,
        onSelected: () => addToPlaylist(pageContext, songIds),
      ),
    if (openAlbum != null && !actions.isUnknownAlbum(song.album))
      AppMenuItem(
        icon: AppIcons.album,
        label: l10n.libraryGoToAlbum,
        onSelected: () => openAlbum(pageContext, song.albumId, song.album.trim()),
      ),
    if (openArtist != null && !actions.isUnknownArtist(song.artist))
      AppMenuItem(
        icon: AppIcons.person,
        label: l10n.libraryGoToArtist,
        onSelected: () => openArtist(pageContext, song.artist.trim()),
      ),
    if (editTags != null)
      AppMenuItem(
        icon: AppIcons.edit,
        label: l10n.tagEditorMenuItem,
        onSelected: () => editTags(pageContext, songIds),
      ),
    if (trimSong != null)
      AppMenuItem(
        icon: AppIcons.contentCut,
        label: l10n.trimSongMenu,
        onSelected: () => trimSong(pageContext, song.id),
      ),
    ?songFileMenuItem(pageContext, openSongFile, song.id),
    AppMenuItem(
      icon: AppIcons.delete,
      label: l10n.deleteFromPhone,
      onSelected: () => deleteSongs(pageContext, songIds),
    ),
  ];
}
