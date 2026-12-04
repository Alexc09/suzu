import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../database/tables.dart';

part 'playlist_queries.g.dart';

/// A playlist with its number of songs, for the playlist list.
class PlaylistSummary {
  const PlaylistSummary(this.playlist, this.songCount,
      {this.totalDurationMs = 0, this.coverSongIds = const []});
  final Playlist playlist;
  final int songCount;

  /// Length of every entry added up (a song in it twice counts twice).
  final int totalDurationMs;

  /// The first different songs in playlist order, for the cover
  /// ([playlistCoverSongCount] at most).
  final List<int> coverSongIds;
}

/// How many songs a playlist cover shows.
const int playlistCoverSongCount = 2;

/// One playlist entry with its playlist's name, for "Export all playlists".
class PlaylistEntryWithName {
  const PlaylistEntryWithName({
    required this.playlistId,
    required this.playlistName,
    required this.songId,
    required this.position,
  });
  final int playlistId;
  final String playlistName;
  final int songId;
  final int position;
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

  /// All playlists with song counts and total length in one grouped query,
  /// by name, plus one query for the cover songs of all of them.
  Stream<List<PlaylistSummary>> watchPlaylistSummaries() {
    final count = playlistSongs.id.count();
    final totalMs = attachedDatabase.songs.durationMs.sum();
    final query = select(playlists).join([
      leftOuterJoin(
          playlistSongs, playlistSongs.playlistId.equalsExp(playlists.id),
          useColumns: false),
      leftOuterJoin(attachedDatabase.songs,
          attachedDatabase.songs.id.equalsExp(playlistSongs.songId),
          useColumns: false),
    ])
      ..addColumns([count, totalMs])
      ..groupBy([playlists.id])
      ..orderBy([
        OrderingTerm.asc(playlists.name.collate(Collate.noCase)),
        OrderingTerm.asc(playlists.id),
      ]);
    return query.watch().asyncMap((rows) async {
      final covers = await _coverSongIds(playlistCoverSongCount);
      return [
        for (final row in rows)
          PlaylistSummary(
            row.readTable(playlists),
            row.read(count) ?? 0,
            totalDurationMs: row.read(totalMs) ?? 0,
            coverSongIds: covers[row.readTable(playlists).id] ?? const [],
          ),
      ];
    });
  }

  /// The first [perPlaylist] different songs of every playlist, by position.
  Future<Map<int, List<int>>> _coverSongIds(int perPlaylist) async {
    final rows = await customSelect(
      'SELECT playlist_id, song_id FROM ('
      ' SELECT playlist_id, song_id, ROW_NUMBER() OVER ('
      '  PARTITION BY playlist_id ORDER BY MIN(position), song_id) AS rank'
      ' FROM playlist_songs GROUP BY playlist_id, song_id)'
      ' WHERE rank <= ? ORDER BY playlist_id, rank',
      variables: [Variable.withInt(perPlaylist)],
      readsFrom: {playlistSongs},
    ).get();
    final byPlaylist = <int, List<int>>{};
    for (final row in rows) {
      (byPlaylist[row.read<int>('playlist_id')] ??= [])
          .add(row.read<int>('song_id'));
    }
    return byPlaylist;
  }

  /// Ids of the playlists that hold [songId], live.
  Stream<Set<int>> watchPlaylistIdsHolding(int songId) {
    final query = selectOnly(playlistSongs, distinct: true)
      ..addColumns([playlistSongs.playlistId])
      ..where(playlistSongs.songId.equals(songId));
    return query.watch().map(
        (rows) => {for (final row in rows) row.read(playlistSongs.playlistId)!});
  }

  /// Every entry of every playlist with the playlist's name, in one query:
  /// playlists by name (ties by id), entries in order. Empty playlists have
  /// no entries, so they are not in the list.
  Future<List<PlaylistEntryWithName>> allEntriesWithPlaylistNames() async {
    final query = select(playlistSongs).join([
      innerJoin(playlists, playlists.id.equalsExp(playlistSongs.playlistId)),
    ])
      ..orderBy([
        OrderingTerm.asc(playlists.name.collate(Collate.noCase)),
        OrderingTerm.asc(playlists.id),
        OrderingTerm.asc(playlistSongs.position),
      ]);
    return [
      for (final row in await query.get())
        PlaylistEntryWithName(
          playlistId: row.readTable(playlists).id,
          playlistName: row.readTable(playlists).name,
          songId: row.readTable(playlistSongs).songId,
          position: row.readTable(playlistSongs).position,
        ),
    ];
  }

  Future<Playlist?> playlistById(int playlistId) =>
      (select(playlists)..where((p) => p.id.equals(playlistId)))
          .getSingleOrNull();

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
