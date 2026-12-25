import 'package:collection/collection.dart';

import '../clock.dart';
import '../database/app_database.dart';
import '../logic/entry_order.dart';
import '../logic/song_sort.dart';
import '../queries/playlist_names.dart';
import '../queries/playlist_queries.dart';

export '../queries/playlist_queries.dart'
    show PlaylistEntrySong, PlaylistEntryWithName, PlaylistSummary, playlistCoverSongCount;

/// A deleted playlist as it was, for Undo: its row and its entries.
class DeletedPlaylist {
  const DeletedPlaylist(this.playlist, this.entries);
  final Playlist playlist;
  final List<PlaylistSong> entries;
}

extension PlaylistSort on Playlist {
  /// The page's sort; null until the user picks one.
  SongSortChoice? get sort => SongSortChoice.fromSaved(sortKey, isDescending: isSortDescending);
}

/// Playlists and their ordered songs.
class PlaylistRepository {
  PlaylistRepository(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  PlaylistQueries get _queries => _db.playlistQueries;

  /// Creates an empty playlist and returns its id. [name] is trimmed and
  /// must not be empty.
  Future<int> create(String name) => _queries.insertPlaylist(_checkedName(name), _clock());

  Future<void> rename(int playlistId, String name) async {
    final updated = await _queries.renamePlaylist(playlistId, _checkedName(name), _clock());
    if (updated == 0) throw StateError('No playlist with id $playlistId.');
  }

  /// Undo of [rename], which made [oldName] into [newName]. False when another playlist, normal or
  /// smart, has [oldName] now: this one then keeps its name. One that is deleted or has a third
  /// name by now stays as it is.
  Future<bool> undoRename(int playlistId, {required String oldName, required String newName}) =>
      _db.transaction(() async {
        final playlist = await _queries.playlistById(playlistId);
        if (playlist?.name != newName) return true;
        final otherNames = await _db.playlistNames(exceptPlaylistId: playlistId);
        if (isPlaylistNameIn(otherNames, oldName)) return false;
        await rename(playlistId, oldName);
        return true;
      });

  /// Remembers how the playlist's page is sorted. The playlist's own order stays as it is.
  Future<void> saveSort(int playlistId, SongSortChoice sort) => _queries.saveSort(playlistId, sort);

  /// Deletes it and returns it as it was (for [restore]), or null when there was none.
  Future<DeletedPlaylist?> delete(int playlistId) => _db.transaction(() async {
    final playlist = await _queries.playlistById(playlistId);
    if (playlist == null) return null;
    final entries = await _queries.entries(playlistId);
    await _queries.deletePlaylist(playlistId);
    return DeletedPlaylist(playlist, entries);
  });

  /// Undo of [delete]: everything comes back as it was, with the same id, so whatever pointed to
  /// the playlist still does. Songs that left the library since stay out. When another playlist has
  /// taken its name since, it gets a number behind it.
  Future<void> restore(DeletedPlaylist deleted) => _db.transaction(() async {
    final otherNames = await _db.playlistNames(exceptPlaylistId: deleted.playlist.id);
    final name = freePlaylistName(otherNames, deleted.playlist.name);
    await _queries.restorePlaylist(deleted.playlist.copyWith(name: name));
    final known = await _queries.existingSongIds({for (final e in deleted.entries) e.songId});
    await _queries.insertEntries([
      for (final entry in deleted.entries)
        if (known.contains(entry.songId)) entry.toCompanion(false),
    ]);
  });

  /// Every playlist's name, smart ones too: names are unique across both kinds (Import playlist
  /// picks a name not taken yet).
  Future<List<String>> allNames() => _db.playlistNames();

  /// Creates a playlist holding [songIds] in order, in one transaction, and returns its id.
  Future<int> createWithSongs(String name, List<int> songIds) => _db.transaction(() async {
    final playlistId = await create(name);
    await addSongs(playlistId, songIds);
    return playlistId;
  });

  Stream<List<PlaylistSummary>> watchPlaylists() => _queries.watchPlaylistSummaries();

  /// For each playlist holding any of [songIds]: which of them it holds, live.
  Stream<Map<int, Set<int>>> watchPlaylistsHoldingAny(List<int> songIds) =>
      _queries.watchPlaylistsHoldingAny(songIds);

  /// Every playlist entry with its playlist's name, in one query (export).
  Future<List<PlaylistEntryWithName>> allEntriesWithPlaylistNames() =>
      _queries.allEntriesWithPlaylistNames();

  Future<Playlist?> playlistById(int playlistId) => _queries.playlistById(playlistId);

  /// Every entry in order with its song's list columns, live (entries and songs).
  Stream<List<PlaylistEntrySong>> watchEntrySongs(int playlistId) =>
      _queries.watchEntrySongs(playlistId);

  /// The songs in order, without missing ones; a song in it twice is there twice.
  Future<List<int>> presentSongIds(int playlistId) => _queries.presentSongIds(playlistId);

  Future<List<PlaylistSong>> entries(int playlistId) => _queries.entries(playlistId);

  /// Adds [songIds] at the end, in the given order.
  Future<void> addSongs(int playlistId, List<int> songIds) {
    return _db.transaction(() async {
      final firstPosition = (await _queries.entries(playlistId)).length;
      await _queries.insertEntries([
        for (var i = 0; i < songIds.length; i++)
          PlaylistSongsCompanion.insert(
            playlistId: playlistId,
            songId: songIds[i],
            position: firstPosition + i,
          ),
      ]);
      await _queries.touch(playlistId, _clock());
    });
  }

  /// Adds [songIds] at the end, in the given order, and returns the new entries' ids (so Undo
  /// can take out exactly these).
  Future<List<int>> addSongsReturningEntryIds(int playlistId, List<int> songIds) =>
      _db.transaction(() async {
        final firstPosition = (await _queries.entries(playlistId)).length;
        await addSongs(playlistId, songIds);
        final entries = await _queries.entries(playlistId);
        return [for (final e in entries.skip(firstPosition)) e.id];
      });

  /// Removes the entries [entryIds] and closes the gaps, in one transaction.
  Future<void> removeEntries(int playlistId, List<int> entryIds) {
    return _db.transaction(() async {
      await _queries.deleteEntries(entryIds);
      final remaining = await _queries.entries(playlistId);
      await _queries.writePositions([for (final e in remaining) e.id]);
      await _queries.touch(playlistId, _clock());
    });
  }

  /// Takes [songIds] out, however often each is in, and returns their entries as they were, in
  /// order (for [putEntriesBack]).
  Future<List<PlaylistSong>> takeSongsOut(int playlistId, Set<int> songIds) =>
      _takeOut(playlistId, (index, entry) => songIds.contains(entry.songId));

  /// Takes out the entry at [index] of the playlist's order (for [putEntriesBack]).
  Future<List<PlaylistSong>> takeEntryOut(int playlistId, int index) =>
      _takeOut(playlistId, (at, entry) => at == index);

  Future<List<PlaylistSong>> _takeOut(
    int playlistId,
    bool Function(int index, PlaylistSong entry) isTaken,
  ) => _db.transaction(() async {
    final taken = [
      for (final (index, entry) in (await _queries.entries(playlistId)).indexed)
        if (isTaken(index, entry)) entry.copyWith(position: index),
    ];
    if (taken.isNotEmpty) await removeEntries(playlistId, [for (final entry in taken) entry.id]);
    return taken;
  });

  /// Undo of [takeSongsOut] and [takeEntryOut]: the songs go back to their old places, all or none.
  /// A song that is gone stays out; nothing happens when the playlist is gone.
  Future<void> putEntriesBack(List<PlaylistSong> taken) => _db.transaction(() async {
    if (taken.isEmpty) return;
    final playlistId = taken.first.playlistId;
    if (await _queries.playlistById(playlistId) == null) return;
    final known = await _queries.existingSongIds({for (final entry in taken) entry.songId});
    // The places count without the songs that are gone.
    final back = <PlaylistSong>[];
    for (final (index, entry) in taken.indexed) {
      if (!known.contains(entry.songId)) continue;
      back.add(entry.copyWith(position: entry.position - (index - back.length)));
    }
    final order = [for (final entry in await _queries.entries(playlistId)) entry.id];
    final newIds = await addSongsReturningEntryIds(playlistId, [for (final e in back) e.songId]);
    for (final (index, entry) in back.indexed) {
      order.insert(entry.position.clamp(0, order.length), newIds[index]);
    }
    await _queries.writePositions(order);
  });

  /// Removes one entry (a song may be in a playlist more than once) and
  /// closes the gap.
  Future<void> removeEntry(int playlistId, int entryId) {
    return _db.transaction(() async {
      await _queries.deleteEntry(entryId);
      final remaining = await _queries.entries(playlistId);
      await _queries.writePositions([for (final e in remaining) e.id]);
      await _queries.touch(playlistId, _clock());
    });
  }

  /// Moves the entry at [fromIndex] to [toIndex] (indexes in the current
  /// order, as a drag-and-drop list reports them).
  Future<void> moveEntry(int playlistId, int fromIndex, int toIndex) {
    return _db.transaction(() async {
      final ids = [for (final e in await _queries.entries(playlistId)) e.id];
      RangeError.checkValidIndex(fromIndex, ids, 'fromIndex');
      RangeError.checkValidIndex(toIndex, ids, 'toIndex');
      ids.insert(toIndex, ids.removeAt(fromIndex));
      await _queries.writePositions(ids);
      await _queries.touch(playlistId, _clock());
    });
  }

  /// Puts the entries [entryIds] in this order ([withOrder]), checked against the playlist as it
  /// is now. Returns the order of all entries from before, which undoes it, or null when nothing
  /// had to change.
  Future<List<int>?> reorder(int playlistId, List<int> entryIds) => _db.transaction(() async {
    final before = [for (final entry in await _queries.entries(playlistId)) entry.id];
    final after = withOrder(before, entryIds);
    if (const ListEquality<int>().equals(before, after)) return null;
    await _queries.writePositions(after);
    await _queries.touch(playlistId, _clock());
    return before;
  });

  String _checkedName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(name, 'name', 'must not be empty');
    }
    return trimmed;
  }
}
