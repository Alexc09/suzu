import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/app_database.dart';
import '../../data/providers.dart';
import '../../data/repositories/favourites_repository.dart';
import '../../data/repositories/playlist_repository.dart';

/// What a tap in Add to playlist for several songs did, for the snackbar and its Undo.
sealed class AddManyResult {
  const AddManyResult({required this.listName, required this.total});

  /// The playlist's name as is, or "Favourites".
  final String listName;

  /// How many songs were picked.
  final int total;

  /// How many of them went in (the rest were already in).
  int get addedCount;
}

class AddedManyToPlaylist extends AddManyResult {
  const AddedManyToPlaylist({
    required super.listName,
    required super.total,
    required this.playlistId,
    required this.entryIds,
  });
  final int playlistId;

  /// The new entries, so Undo takes out exactly these.
  final List<int> entryIds;

  @override
  int get addedCount => entryIds.length;
}

class AddedManyToFavourites extends AddManyResult {
  const AddedManyToFavourites({
    required super.listName,
    required super.total,
    required this.songIds,
  });

  /// The songs that were not favourites before.
  final List<int> songIds;

  @override
  int get addedCount => songIds.length;
}

/// The writes of Add to playlist for several songs, each in one transaction. Kept outside the
/// sheet's view model because Undo runs after the sheet (and its view model) has closed.
class AddManyWriter {
  AddManyWriter(this._db, this._playlists, this._favourites);

  final AppDatabase _db;
  final PlaylistRepository _playlists;
  final FavouritesRepository _favourites;

  /// Adds [missing] (in order) at the end of the playlist.
  Future<AddedManyToPlaylist> addToPlaylist({
    required int playlistId,
    required String name,
    required List<int> missing,
    required int total,
  }) async => AddedManyToPlaylist(
    listName: name,
    total: total,
    playlistId: playlistId,
    entryIds: missing.isEmpty
        ? const []
        : await _playlists.addSongsReturningEntryIds(playlistId, missing),
  );

  /// Makes a playlist called [name] holding [songIds] in order.
  Future<AddedManyToPlaylist> createWithSongs(String name, List<int> songIds) =>
      _db.transaction(() async {
        final id = await _playlists.create(name);
        return addToPlaylist(playlistId: id, name: name, missing: songIds, total: songIds.length);
      });

  Future<AddedManyToFavourites> addFavourites({
    required String name,
    required List<int> missing,
    required int total,
  }) async {
    await _db.transaction(() async {
      for (final id in missing) {
        await _favourites.addFavourite(id);
      }
    });
    return AddedManyToFavourites(listName: name, total: total, songIds: missing);
  }

  /// Undo: takes out exactly the songs [result] put in.
  Future<void> undo(AddManyResult result) => switch (result) {
    AddedManyToPlaylist(:final playlistId, :final entryIds) =>
      entryIds.isEmpty ? Future<void>.value() : _playlists.removeEntries(playlistId, entryIds),
    AddedManyToFavourites(:final songIds) => _db.transaction(() async {
      for (final id in songIds) {
        await _favourites.removeFavourite(id);
      }
    }),
  };
}

final addManyWriterProvider = Provider<AddManyWriter>(
  (ref) => AddManyWriter(
    ref.watch(databaseProvider),
    ref.watch(playlistRepositoryProvider),
    ref.watch(favouritesRepositoryProvider),
  ),
);
