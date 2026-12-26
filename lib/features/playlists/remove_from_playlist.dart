import 'package:flutter/widgets.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/save_or_tell.dart';
import '../../core/widgets/undo_snackbar.dart';
import 'playlist_editor.dart';

/// The selection list key of a playlist page's songs.
Object playlistListKey(int playlistId) => ('playlist', playlistId);

/// The playlist a selection list key belongs to, or null for any other list.
int? playlistIdOfListKey(Object? listKey) => switch (listKey) {
  ('playlist', final int playlistId) => playlistId,
  _ => null,
};

/// "Remove from playlist" on ticked songs (review R1-D05): takes every entry of [songIds] out
/// of the playlist [playlistName] (the files stay on the phone) and offers Undo. [context] is
/// where the snackbar shows.
Future<void> removeSongsFromPlaylist(
  BuildContext context, {
  required PlaylistEditor editor,
  required int playlistId,
  required String playlistName,
  required List<int> songIds,
}) async {
  if (songIds.isEmpty) return;
  final l10n = AppLocalizations.of(context);
  final removed = await saveOrTell(context, () => editor.removeSongs(playlistId, songIds.toSet()));
  if (removed == null || removed.isEmpty || !context.mounted) return;
  showAppSnackBar(
    context,
    // How many, like "Added 2 songs to …" (review R2-F07).
    message: l10n.playlistsRemovedSongsFrom(songIds.toSet().length, playlistName),
    onUndo: () => editor.restore(removed),
  );
}
