import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../database/tables.dart';

part 'playlist_queries.g.dart';

/// A playlist with its number of songs, for the playlist list.
class PlaylistSummary {
  const PlaylistSummary(
    this.playlist,
    this.songCount, {
    this.totalDurationMs = 0,
    this.coverSongIds = const [],
  });
  final Playlist playlist;
  final int songCount;

  /// Length of every entry added up (a song in it twice counts twice).
  final int totalDurationMs;

  /// The first different songs in playlist order, for the cover
  /// ([playlistCoverSongCount] at most).
  final List<int> coverSongIds;
}

/// One playlist entry with the columns a playlist page shows.
class PlaylistEntrySong {
  const PlaylistEntrySong({
    required this.songId,
    required this.isPresent,
    this.title = '',
    this.artist = '',
    this.durationMs = 0,
  });

  final int songId;

  /// False when the song is missing (file gone or deleted from the phone): the page leaves the
  /// entry out but keeps it, so the song comes back with an Undo or a rescan.
  final bool isPresent;
  final String title;
  final String artist;
  final int durationMs;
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
class PlaylistQueries extends DatabaseAccessor<AppDatabase> with _$PlaylistQueriesMixin {
  PlaylistQueries(super.attachedDatabase);

  Future<int> insertPlaylist(String name, DateTime now) =>
      into(playlists).insert(PlaylistsCompanion.insert(name: name, createdAt: now, updatedAt: now));

  Future<int> renamePlaylist(int playlistId, String name, DateTime now) =>
      (update(playlists)..where((p) => p.id.equals(playlistId))).write(
        PlaylistsCompanion(name: Value(name), updatedAt: Value(now)),
      );

  Future<void> touch(int playlistId, DateTime now) => (update(
    playlists,
  )..where((p) => p.id.equals(playlistId))).write(PlaylistsCompanion(updatedAt: Value(now)));

  /// Deletes the playlist; its entries go with it (foreign key cascade).
  Future<int> deletePlaylist(int playlistId) =>
      (delete(playlists)..where((p) => p.id.equals(playlistId))).go();

  /// Puts a deleted row back with its own id.
  Future<void> restorePlaylist(Playlist playlist) => into(playlists).insert(playlist);

  /// Which of [songIds] still have a song row (missing files included).
  Future<Set<int>> existingSongIds(Set<int> songIds) async {
    final songs = attachedDatabase.songs;
    final query = selectOnly(songs)..addColumns([songs.id]);
    return {for (final row in await query.get()) row.read(songs.id)!}.intersection(songIds);
  }

  /// All playlists with song counts and total length in one grouped query,
  /// by name, plus one query for the cover songs of all of them. Missing songs
  /// (file gone or deleted from the phone) are not counted and never a cover;
  /// the stream re-emits when the songs table changes.
  Stream<List<PlaylistSummary>> watchPlaylistSummaries() {
    final songs = attachedDatabase.songs;
    final count = songs.id.count();
    final totalMs = songs.durationMs.sum();
    final query =
        select(playlists).join([
            leftOuterJoin(
              playlistSongs,
              playlistSongs.playlistId.equalsExp(playlists.id),
              useColumns: false,
            ),
            leftOuterJoin(
              songs,
              songs.id.equalsExp(playlistSongs.songId) & songs.isMissing.equals(false),
              useColumns: false,
            ),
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

  /// The first [perPlaylist] different present songs of every playlist, by position.
  Future<Map<int, List<int>>> _coverSongIds(int perPlaylist) async {
    final rows = await customSelect(
      'SELECT playlist_id, song_id FROM ('
      ' SELECT playlist_id, song_id, ROW_NUMBER() OVER ('
      '  PARTITION BY playlist_id ORDER BY MIN(position), song_id) AS rank'
      ' FROM playlist_songs JOIN songs ON songs.id = playlist_songs.song_id'
      ' WHERE songs.is_missing = 0'
      ' GROUP BY playlist_id, song_id)'
      ' WHERE rank <= ? ORDER BY playlist_id, rank',
      variables: [Variable.withInt(perPlaylist)],
      readsFrom: {playlistSongs, attachedDatabase.songs},
    ).get();
    final byPlaylist = <int, List<int>>{};
    for (final row in rows) {
      (byPlaylist[row.read<int>('playlist_id')] ??= []).add(row.read<int>('song_id'));
    }
    return byPlaylist;
  }

  /// Ids of the playlists that hold [songId], live.
  Stream<Set<int>> watchPlaylistIdsHolding(int songId) {
    final query = selectOnly(playlistSongs, distinct: true)
      ..addColumns([playlistSongs.playlistId])
      ..where(playlistSongs.songId.equals(songId));
    return query.watch().map(
      (rows) => {for (final row in rows) row.read(playlistSongs.playlistId)!},
    );
  }

  /// For each playlist holding any of [songIds]: which of them it holds, live (Add to playlist
  /// for several songs).
  Stream<Map<int, Set<int>>> watchPlaylistsHoldingAny(List<int> songIds) {
    final query = selectOnly(playlistSongs, distinct: true)
      ..addColumns([playlistSongs.playlistId, playlistSongs.songId])
      ..where(playlistSongs.songId.isIn(songIds));
    return query.watch().map((rows) {
      final byPlaylist = <int, Set<int>>{};
      for (final row in rows) {
        final int playlistId = row.read(playlistSongs.playlistId)!;
        final int songId = row.read(playlistSongs.songId)!;
        (byPlaylist[playlistId] ??= <int>{}).add(songId);
      }
      return byPlaylist;
    });
  }

  /// Every entry of every playlist with the playlist's name, in one query:
  /// playlists by name (ties by id), entries in order. Empty playlists have
  /// no entries, so they are not in the list.
  Future<List<PlaylistEntryWithName>> allEntriesWithPlaylistNames() async {
    final query =
        select(
          playlistSongs,
        ).join([innerJoin(playlists, playlists.id.equalsExp(playlistSongs.playlistId))])..orderBy([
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
      (select(playlists)..where((p) => p.id.equals(playlistId))).getSingleOrNull();

  Future<List<Playlist>> allPlaylists() => select(playlists).get();

  /// Entries of a playlist in order.
  Future<List<PlaylistSong>> entries(int playlistId) =>
      (select(playlistSongs)
            ..where((e) => e.playlistId.equals(playlistId))
            ..orderBy([(e) => OrderingTerm.asc(e.position)]))
          .get();

  /// Every entry of a playlist in order with its song's list columns, live:
  /// re-emitted when the entries or the songs change. Entries of missing songs
  /// are kept (with [PlaylistEntrySong.isPresent] false), so a page can map a
  /// shown row back to its entry's place.
  Stream<List<PlaylistEntrySong>> watchEntrySongs(int playlistId) =>
      _entrySongs(playlistId).watch().map((rows) => rows.map(_entrySong).toList());

  /// The ids of a playlist's present songs, in order.
  Future<List<int>> presentSongIds(int playlistId) async => [
    for (final row in await _entrySongs(playlistId).get())
      if (_entrySong(row) case PlaylistEntrySong(isPresent: true, :final songId)) songId,
  ];

  JoinedSelectStatement<HasResultSet, dynamic> _entrySongs(int playlistId) {
    final songs = attachedDatabase.songs;
    return selectOnly(playlistSongs).join([
        leftOuterJoin(songs, songs.id.equalsExp(playlistSongs.songId), useColumns: false),
      ])
      ..addColumns([
        playlistSongs.songId, songs.isMissing, songs.title, //
        songs.artist, songs.durationMs,
      ])
      ..where(playlistSongs.playlistId.equals(playlistId))
      ..orderBy([OrderingTerm.asc(playlistSongs.position)]);
  }

  PlaylistEntrySong _entrySong(TypedResult row) {
    final songs = attachedDatabase.songs;
    final songId = row.read(playlistSongs.songId)!;
    if (row.read(songs.isMissing) != false) {
      return PlaylistEntrySong(songId: songId, isPresent: false);
    }
    return PlaylistEntrySong(
      songId: songId,
      isPresent: true,
      title: row.read(songs.title)!,
      artist: row.read(songs.artist)!,
      durationMs: row.read(songs.durationMs)!,
    );
  }

  Future<void> insertEntries(List<PlaylistSongsCompanion> rows) =>
      batch((b) => b.insertAll(playlistSongs, rows));

  Future<int> deleteEntry(int entryId) =>
      (delete(playlistSongs)..where((e) => e.id.equals(entryId))).go();

  Future<int> deleteEntries(List<int> entryIds) =>
      (delete(playlistSongs)..where((e) => e.id.isIn(entryIds))).go();

  /// Writes `position = index` for each entry id, in one batch.
  Future<void> writePositions(List<int> entryIdsInOrder) {
    return batch((b) {
      for (var i = 0; i < entryIdsInOrder.length; i++) {
        b.update(
          playlistSongs,
          PlaylistSongsCompanion(position: Value(i)),
          where: (e) => e.id.equals(entryIdsInOrder[i]),
        );
      }
    });
  }
}
