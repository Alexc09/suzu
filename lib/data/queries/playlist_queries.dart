import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../database/tables.dart';

part 'playlist_queries.g.dart';

/// A playlist with its number of songs, for the playlist list.
class PlaylistSummary {
  const PlaylistSummary(this.playlist, this.songCount);
  final Playlist playlist;
  final int songCount;
}

@DriftAccessor(tables: [Playlists, PlaylistSongs])
class PlaylistQueries extends DatabaseAccessor<AppDatabase>
    with _$PlaylistQueriesMixin {
  PlaylistQueries(super.attachedDatabase);

  Future<int> insertPlaylist(String name, DateTime now) =>
      into(playlists).insert(PlaylistsCompanion.insert(
          name: name, createdAt: now, updatedAt: now));

  Future<int> renamePlaylist(int playlistId, String name, DateTime now) =>
      (update(playlists)..where((p) => p.id.equals(playlistId))).write(
          PlaylistsCompanion(name: Value(name), updatedAt: Value(now)));

  Future<void> touch(int playlistId, DateTime now) =>
      (update(playlists)..where((p) => p.id.equals(playlistId)))
          .write(PlaylistsCompanion(updatedAt: Value(now)));

  /// Deletes the playlist; its entries go with it (foreign key cascade).
  Future<int> deletePlaylist(int playlistId) =>
      (delete(playlists)..where((p) => p.id.equals(playlistId))).go();

  /// All playlists with song counts in one grouped query, by name.
  Stream<List<PlaylistSummary>> watchPlaylistSummaries() {
    final count = playlistSongs.id.count();
    final query = select(playlists).join([
      leftOuterJoin(
          playlistSongs, playlistSongs.playlistId.equalsExp(playlists.id),
          useColumns: false),
    ])
      ..addColumns([count])
      ..groupBy([playlists.id])
      ..orderBy([
        OrderingTerm.asc(playlists.name.collate(Collate.noCase)),
        OrderingTerm.asc(playlists.id),
      ]);
    return query.watch().map((rows) => [
          for (final row in rows)
            PlaylistSummary(row.readTable(playlists), row.read(count) ?? 0),
        ]);
  }

  Future<List<Playlist>> allPlaylists() => select(playlists).get();

  /// Entries of a playlist in order.
  Future<List<PlaylistSong>> entries(int playlistId) =>
      (select(playlistSongs)
            ..where((e) => e.playlistId.equals(playlistId))
            ..orderBy([(e) => OrderingTerm.asc(e.position)]))
          .get();

  Stream<List<PlaylistSong>> watchEntries(int playlistId) =>
      (select(playlistSongs)
            ..where((e) => e.playlistId.equals(playlistId))
            ..orderBy([(e) => OrderingTerm.asc(e.position)]))
          .watch();

  Future<void> insertEntries(List<PlaylistSongsCompanion> rows) =>
      batch((b) => b.insertAll(playlistSongs, rows));

  Future<int> deleteEntry(int entryId) =>
      (delete(playlistSongs)..where((e) => e.id.equals(entryId))).go();

  /// Writes `position = index` for each entry id, in one batch.
  Future<void> writePositions(List<int> entryIdsInOrder) {
    return batch((b) {
      for (var i = 0; i < entryIdsInOrder.length; i++) {
        b.update(playlistSongs, PlaylistSongsCompanion(position: Value(i)),
            where: (e) => e.id.equals(entryIdsInOrder[i]));
      }
    });
  }
}
