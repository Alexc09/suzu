import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/app_database.dart' show PlaylistSong;
import '../../data/providers.dart';
import '../../data/repositories/playlist_repository.dart';

/// Playlist changes that several screens share (Playlists, a playlist page, Add to playlist),
/// each with its Undo (spec §6.23).
class PlaylistEditor {
  PlaylistEditor(this._playlists);

  final PlaylistRepository _playlists;

  Future<int> create(String name) => _playlists.create(name);

  Future<void> rename(int playlistId, String name) => _playlists.rename(playlistId, name);

  /// Removes the entry at [index] (in the playlist's order). [restore] is its Undo.
  Future<List<PlaylistSong>> removeAt(int playlistId, int index) =>
      _playlists.takeEntryOut(playlistId, index);

  /// Removes every entry of [songIds] (Remove from playlist on ticked songs). [restore] is its Undo.
  Future<List<PlaylistSong>> removeSongs(int playlistId, Set<int> songIds) =>
      _playlists.takeSongsOut(playlistId, songIds);

  /// Undo of a removal: every song goes back to its old place.
  Future<void> restore(List<PlaylistSong> removed) => _playlists.putEntriesBack(removed);
}

final playlistEditorProvider = Provider<PlaylistEditor>(
  (ref) => PlaylistEditor(ref.watch(playlistRepositoryProvider)),
);
