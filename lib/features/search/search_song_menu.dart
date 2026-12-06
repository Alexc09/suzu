import 'package:flutter/widgets.dart';

import '../../core/delete/delete_songs_seam.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_icons.dart';
import '../../core/widgets/song_menu.dart';
import 'search_actions.dart';

/// A song result's ⋮ menu (design tonal-search.js, the same song menu as elsewhere): Play next ·
/// Add to end of queue · Add to playlist… · Edit tags · Delete from phone. Items whose
/// [actions] callback is not wired are left out. [pageContext] runs the actions, because the
/// result row may be gone by the time an item is picked. Search is not a song list, so a
/// delete has no place: its Undo floats.
List<SongMenuItem> searchSongMenuItems({
  required BuildContext pageContext,
  required SearchActions actions,
  required DeleteSongs deleteSongs,
  required int songId,
}) {
  final l10n = AppLocalizations.of(pageContext);
  final songIds = [songId];
  final playNext = actions.onPlayNext;
  final addToEnd = actions.onAddToEnd;
  final addToPlaylist = actions.onAddToPlaylist;
  final editTags = actions.onEditTags;
  return [
    if (playNext != null)
      SongMenuItem(
        icon: AppIcons.playlistPlay,
        label: l10n.libraryPlayNext,
        onSelected: () => playNext(songIds),
      ),
    if (addToEnd != null)
      SongMenuItem(
        icon: AppIcons.queueMusic,
        label: l10n.libraryAddToEndOfQueue,
        onSelected: () => addToEnd(songIds),
      ),
    if (addToPlaylist != null)
      SongMenuItem(
        icon: AppIcons.playlistAdd,
        label: l10n.libraryAddToPlaylist,
        onSelected: () => addToPlaylist(pageContext, songIds),
      ),
    if (editTags != null)
      SongMenuItem(
        icon: AppIcons.edit,
        label: l10n.tagEditorMenuItem,
        onSelected: () => editTags(pageContext, songIds),
      ),
    SongMenuItem(
      icon: AppIcons.delete,
      label: l10n.deleteFromPhone,
      onSelected: () => deleteSongs(pageContext, songIds),
    ),
  ];
}
