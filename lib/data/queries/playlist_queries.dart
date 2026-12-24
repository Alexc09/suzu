import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../database/tables.dart';
import '../logic/song_sort.dart';
import 'library_song.dart';
import 'raw_column.dart';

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

/// One playlist entry with its song.
class PlaylistEntrySong {
  const PlaylistEntrySong(this.entryId, this.songId, this.song);

  /// Tells two entries of the same song apart.
  final int entryId;
  final int songId;

  /// Null when the song is missing (file gone or deleted from the phone): the page leaves the
  /// entry out but keeps it, so the song comes back with an Undo or a rescan.
  final LibrarySong? song;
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

  /// Leaves `updatedAt` alone: the playlist itself does not change.
  Future<void> saveSort(int playlistId, SongSortChoice sort) =>
      (update(playlists)..where((p) => p.id.equals(playlistId))).write(
        PlaylistsCompanion(
          sortKey: Value(sort.key.name),
          isSortDescending: Value(sort.isDescending),
        ),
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

  /// For each playlist holding any of [songIds]: which of them it holds, live (Add to playlist).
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
        selectOnly(playlistSongs).join([
            innerJoin(
              playlists,
              playlists.id.equalsExp(playlistSongs.playlistId),
              useColumns: false,
            ),
          ])
          ..addColumns([playlists.id, playlists.name, playlistSongs.songId, playlistSongs.position])
          ..orderBy([
            OrderingTerm.asc(playlists.name.collate(Collate.noCase)),
            OrderingTerm.asc(playlists.id),
            OrderingTerm.asc(playlistSongs.position),
          ]);
    final playlistId = rawReader(playlists.id);
    final playlistName = rawReader(playlists.name);
    final songId = rawReader(playlistSongs.songId);
    final position = rawReader(playlistSongs.position);
    return [
      for (final row in await query.get())
        PlaylistEntryWithName(
          playlistId: playlistId(row)!,
          playlistName: playlistName(row)!,
          songId: songId(row)!,
          position: position(row)!,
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
  /// are kept (with [PlaylistEntrySong.song] null), so a page can map a
  /// shown row back to its entry's place.
  Stream<List<PlaylistEntrySong>> watchEntrySongs(int playlistId) =>
      _entrySongs(playlistId).watch().map((rows) => rows.map(_entrySong).toList());

  /// The ids of a playlist's present songs, in order.
  Future<List<int>> presentSongIds(int playlistId) async => [
    for (final row in await _entrySongs(playlistId).get())
      if (_entrySong(row) case PlaylistEntrySong(song: _?, :final songId)) songId,
  ];

  JoinedSelectStatement<HasResultSet, dynamic> _entrySongs(int playlistId) {
    final songs = attachedDatabase.songs;
    return selectOnly(
        playlistSongs,
      ).join([leftOuterJoin(songs, songs.id.equalsExp(playlistSongs.songId), useColumns: false)])
      ..addColumns([
        playlistSongs.id,
        playlistSongs.songId,
        songs.isMissing,
        ...attachedDatabase.songQueries.librarySongColumns,
      ])
      ..where(playlistSongs.playlistId.equals(playlistId))
      ..orderBy([OrderingTerm.asc(playlistSongs.position)]);
  }

  late final _entryIdOf = rawReader(playlistSongs.id);
  late final _entrySongIdOf = rawReader(playlistSongs.songId);
  late final _isMissingOf = rawReader(attachedDatabase.songs.isMissing);

  PlaylistEntrySong _entrySong(TypedResult row) => PlaylistEntrySong(
    _entryIdOf(row)!,
    _entrySongIdOf(row)!,
    _isMissingOf(row) == false ? attachedDatabase.songQueries.librarySongOf(row) : null,
  );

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
