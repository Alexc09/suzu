import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../data/repositories/playlist_repository.dart';

/// A deleted playlist, kept so "Undo" on the snackbar can bring it back with its songs.
@immutable
class DeletedPlaylist {
  const DeletedPlaylist({required this.name, required this.songIds});
  final String name;
  final List<int> songIds;
}

/// A song taken out of a playlist, kept for "Undo".
@immutable
class RemovedEntry {
  const RemovedEntry({required this.playlistId, required this.songId, required this.position});
  final int playlistId;
  final int songId;

  /// Where the song was (0 = first), so Undo puts it back in the same place.
  final int position;
}

/// Playlist changes that several screens share (Playlists, a playlist page, Add to playlist),
/// each with its Undo (spec §6.23).
class PlaylistEditor {
  PlaylistEditor(this._playlists);

  final PlaylistRepository _playlists;

  Future<int> create(String name) => _playlists.create(name);

  Future<void> rename(int playlistId, String name) => _playlists.rename(playlistId, name);

  /// Deletes the playlist and returns what Undo needs.
  Future<DeletedPlaylist> delete(int playlistId, String name) async {
    final entries = await _playlists.entries(playlistId);
    await _playlists.delete(playlistId);
    return DeletedPlaylist(name: name, songIds: [for (final e in entries) e.songId]);
  }

  /// Undo of [delete]: a new playlist with the same name and songs in the same order.
  Future<int> restore(DeletedPlaylist deleted) async {
    final id = await _playlists.create(deleted.name);
    if (deleted.songIds.isNotEmpty) {
      await _playlists.addSongs(id, deleted.songIds);
    }
    return id;
  }

  /// "New playlist" from Add to playlist: makes it and puts [songId] in first.
  Future<int> createWithSong(String name, int songId) async {
    final id = await _playlists.create(name);
    await _playlists.addSongs(id, [songId]);
    return id;
  }

  Future<void> addSong(int playlistId, int songId) => _playlists.addSongs(playlistId, [songId]);

  /// Removes the entry at [index] (in the playlist's order).
  Future<RemovedEntry> removeAt(int playlistId, int index) async {
    final entries = await _playlists.entries(playlistId);
    RangeError.checkValidIndex(index, entries, 'index');
    final entry = entries[index];
    await _playlists.removeEntry(playlistId, entry.id);
    return RemovedEntry(playlistId: playlistId, songId: entry.songId, position: index);
  }

  /// Removes the last time [songId] appears in the playlist (Add to playlist's "take the song
  /// out"). Null when the song is not in it.
  Future<RemovedEntry?> removeSong(int playlistId, int songId) async {
    final entries = await _playlists.entries(playlistId);
    final index = entries.lastIndexWhere((e) => e.songId == songId);
    if (index < 0) return null;
    return removeAt(playlistId, index);
  }

  /// Removes every entry of [songIds] (Remove from playlist on ticked songs). The entries come
  /// back in [restoreEntries]' order.
  Future<List<RemovedEntry>> removeSongs(int playlistId, Set<int> songIds) async {
    final entries = await _playlists.entries(playlistId);
    final removed = <RemovedEntry>[];
    // From the end, so the places of the entries still to remove do not move.
    for (var index = entries.length - 1; index >= 0; index--) {
      final entry = entries[index];
      if (!songIds.contains(entry.songId)) continue;
      await _playlists.removeEntry(playlistId, entry.id);
      removed.add(RemovedEntry(playlistId: playlistId, songId: entry.songId, position: index));
    }
    return removed;
  }

  /// Undo of [removeSongs]: every song goes back to its old place.
  Future<void> restoreEntries(List<RemovedEntry> removed) async {
    final firstPlaceFirst = [...removed]..sort((a, b) => a.position.compareTo(b.position));
    for (final entry in firstPlaceFirst) {
      await restoreEntry(entry);
    }
  }

  /// Undo of a removal: the song goes back to its old place.
  Future<void> restoreEntry(RemovedEntry removed) async {
    await _playlists.addSongs(removed.playlistId, [removed.songId]);
    final count = (await _playlists.entries(removed.playlistId)).length;
    final target = removed.position.clamp(0, count - 1);
    if (target != count - 1) {
      await _playlists.moveEntry(removed.playlistId, count - 1, target);
    }
  }

  /// Swaps the entries at [firstIndex] and [secondIndex] (places in the whole playlist); the
  /// entries between them stay where they are.
  Future<void> swap(int playlistId, int firstIndex, int secondIndex) =>
      _playlists.swapEntries(playlistId, firstIndex, secondIndex);
}

final playlistEditorProvider = Provider<PlaylistEditor>(
  (ref) => PlaylistEditor(ref.watch(playlistRepositoryProvider)),
);
