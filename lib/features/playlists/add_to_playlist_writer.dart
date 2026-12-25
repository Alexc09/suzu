import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/app_database.dart';
import '../../data/providers.dart';
import '../../data/repositories/favourites_repository.dart';
import '../../data/repositories/playlist_repository.dart';

/// A list of the Add to playlist sheet: a playlist's id, or null for Favourites.
typedef AddTarget = int?;

/// What the sheet's button saves for [songIds]. Songs already in a list are not added again.
@immutable
class PlaylistChanges {
  const PlaylistChanges({
    required this.songIds,
    this.addTo = const [],
    this.takeOutOf = const [],
    this.newPlaylistName,
  });

  final List<int> songIds;
  final List<AddTarget> addTo;
  final List<AddTarget> takeOutOf;

  /// A playlist to make, with all songs in it.
  final String? newPlaylistName;
}

/// What a save changed, so Undo puts back exactly that.
class SavedPlaylistChanges {
  int? _newPlaylistId;
  final Map<int, List<int>> _addedEntryIds = {};
  final List<int> _addedFavourites = [];
  final List<List<PlaylistSong>> _takenEntries = [];
  final Map<int, DateTime> _takenFavourites = {};
}

/// The writes of Add to playlist: one save and one Undo are each one transaction. Outside the
/// sheet's view model, because Undo runs after the sheet has closed.
class AddToPlaylistWriter {
  AddToPlaylistWriter(this._db, this._playlists, this._favourites);

  final AppDatabase _db;
  final PlaylistRepository _playlists;
  final FavouritesRepository _favourites;

  Future<SavedPlaylistChanges> save(PlaylistChanges changes) => _db.transaction(() async {
    final saved = SavedPlaylistChanges();
    final newName = changes.newPlaylistName;
    if (newName != null) {
      final id = await _playlists.create(newName);
      saved._newPlaylistId = id;
      await _addToPlaylist(id, changes.songIds, saved);
    }
    for (final target in changes.addTo) {
      await (target == null
          ? _addToFavourites(changes.songIds, saved)
          : _addToPlaylist(target, changes.songIds, saved));
    }
    for (final target in changes.takeOutOf) {
      for (final songId in changes.songIds) {
        if (target != null) {
          saved._takenEntries.add(await _playlists.takeSongsOut(target, {songId}));
        } else if (await _favourites.takeOut(songId) case final addedAt?) {
          saved._takenFavourites[songId] = addedAt;
        }
      }
    }
    return saved;
  });

  Future<void> _addToPlaylist(int playlistId, List<int> songIds, SavedPlaylistChanges saved) async {
    final held = {for (final entry in await _playlists.entries(playlistId)) entry.songId};
    saved._addedEntryIds[playlistId] = await _playlists.addSongsReturningEntryIds(playlistId, [
      for (final id in songIds)
        if (!held.contains(id)) id,
    ]);
  }

  Future<void> _addToFavourites(List<int> songIds, SavedPlaylistChanges saved) async {
    for (final id in songIds) {
      if (await _favourites.isFavourite(id)) continue;
      await _favourites.addFavourite(id);
      saved._addedFavourites.add(id);
    }
  }

  /// Puts everything back as it was. A playlist made by the save goes too, unless the user has put
  /// other songs in it since.
  Future<void> undo(SavedPlaylistChanges saved) => _db.transaction(() async {
    for (final MapEntry(key: playlistId, value: entryIds) in saved._addedEntryIds.entries) {
      await _playlists.removeEntries(playlistId, entryIds);
    }
    final newPlaylistId = saved._newPlaylistId;
    if (newPlaylistId != null && (await _playlists.entries(newPlaylistId)).isEmpty) {
      await _playlists.delete(newPlaylistId);
    }
    for (final id in saved._addedFavourites) {
      await _favourites.removeFavourite(id);
    }
    for (final taken in saved._takenEntries) {
      await _playlists.putEntriesBack(taken);
    }
    for (final MapEntry(key: songId, value: addedAt) in saved._takenFavourites.entries) {
      await _favourites.putBack(songId, addedAt);
    }
  });
}

final addToPlaylistWriterProvider = Provider<AddToPlaylistWriter>(
  (ref) => AddToPlaylistWriter(
    ref.watch(databaseProvider),
    ref.watch(playlistRepositoryProvider),
    ref.watch(favouritesRepositoryProvider),
  ),
);
