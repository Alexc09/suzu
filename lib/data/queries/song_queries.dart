import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../database/tables.dart';
import 'analysis_queries.dart';
import 'library_song.dart';
import 'raw_column.dart';

part 'song_queries.g.dart';

@DriftAccessor(tables: [Songs, MusicFolders])
class SongQueries extends DatabaseAccessor<AppDatabase> with _$SongQueriesMixin {
  SongQueries(super.attachedDatabase);

  /// Every song row, missing ones included (the library sync needs them all).
  Future<List<Song>> allSongs() => select(songs).get();

  /// Saves the measured length of the songs whose row has none (0: Android does not know it). Their
  /// saved chords, made while it was not known, stay usable: they get it too.
  Future<void> fillInLengths(Map<int, int> lengthMsBySongId) => transaction(() async {
    final chords = attachedDatabase.songChordResults;
    for (final MapEntry(key: songId, value: lengthMs) in lengthMsBySongId.entries) {
      final filled =
          await (update(songs)..where((s) => s.id.equals(songId) & s.durationMs.equals(0))).write(
            SongsCompanion(durationMs: Value(lengthMs)),
          );
      if (filled == 0) continue;
      await (update(chords)..where((c) => c.songId.equals(songId) & c.songDurationMs.equals(0)))
          .write(SongChordResultsCompanion(songDurationMs: Value(lengthMs)));
    }
  });

  Future<Song?> songById(int songId) =>
      (select(songs)..where((s) => s.id.equals(songId))).getSingleOrNull();

  /// Songs whose files are present, by title (ties by id).
  Stream<List<Song>> watchPresentSongs() {
    final query = select(songs)
      ..where((s) => s.isMissing.equals(false))
      ..orderBy([
        (s) => OrderingTerm.asc(s.title.collate(Collate.noCase)),
        (s) => OrderingTerm.asc(s.id),
      ]);
    return query.watch();
  }

  /// Present songs with only the list-row columns, by id, re-emitted when
  /// the songs table changes. Screens sort in the background.
  Stream<List<LibrarySong>> watchLibrarySongs() {
    final query = _librarySongColumns()..orderBy([OrderingTerm.asc(songs.id)]);
    return query.watch().map((rows) => [for (final r in rows) librarySongOf(r)]);
  }

  /// The file of each present song, by song id: its path from the storage root and when it changed.
  Future<Map<int, SongFile>> presentSongFiles() async {
    final query = selectOnly(songs)
      ..addColumns([songs.id, songs.relativePath, songs.fileName, songs.dateModifiedSec])
      ..where(songs.isMissing.equals(false));
    final id = rawReader(songs.id);
    final relativePath = rawReader(songs.relativePath);
    final fileName = rawReader(songs.fileName);
    final modifiedSec = rawReader(songs.dateModifiedSec);
    return {
      for (final row in await query.get())
        id(row)!: (path: '${relativePath(row)}${fileName(row)}', modifiedSec: modifiedSec(row)!),
    };
  }

  /// Present songs of [songIds] with the list-row columns, in [songIds]
  /// order (an id given twice comes back twice). Missing files and unknown
  /// ids are left out.
  Future<List<LibrarySong>> librarySongsByIds(List<int> songIds) async {
    if (songIds.isEmpty) return const [];
    final query = _librarySongColumns()..where(songs.id.isIn(songIds.toSet()));
    final rows = await query.get();
    final byId = {for (final song in rows.map(librarySongOf)) song.id: song};
    return [for (final id in songIds) ?byId[id]];
  }

  JoinedSelectStatement<HasResultSet, dynamic> _librarySongColumns() => selectOnly(songs)
    ..addColumns(librarySongColumns)
    ..where(songs.isMissing.equals(false));

  /// The columns [librarySongOf] reads.
  List<GeneratedColumn<Object>> get librarySongColumns => [
    songs.id, songs.mediaStoreId, songs.title, songs.artist, //
    songs.album, songs.relativePath, songs.durationMs, //
    songs.dateAddedSec, songs.year, songs.trackNumber,
  ];

  /// The list-row columns of a row that selected [librarySongColumns].
  late final LibrarySong Function(TypedResult row) librarySongOf = _librarySongReader();

  LibrarySong Function(TypedResult row) _librarySongReader() {
    final id = rawReader(songs.id);
    final mediaStoreId = rawReader(songs.mediaStoreId);
    final title = rawReader(songs.title);
    final artist = rawReader(songs.artist);
    final album = rawReader(songs.album);
    final relativePath = rawReader(songs.relativePath);
    final durationMs = rawReader(songs.durationMs);
    final dateAddedSec = rawReader(songs.dateAddedSec);
    final year = rawReader(songs.year);
    final trackNumber = rawReader(songs.trackNumber);
    return (row) => LibrarySong(
      id: id(row)!,
      mediaStoreId: mediaStoreId(row)!,
      title: title(row)!,
      artist: artist(row)!,
      album: album(row)!,
      relativePath: relativePath(row)!,
      durationMs: durationMs(row)!,
      dateAddedSec: dateAddedSec(row)!,
      year: year(row),
      trackNumber: trackNumber(row),
    );
  }

  Future<List<Song>> songsByIds(Iterable<int> songIds) =>
      (select(songs)..where((s) => s.id.isIn(songIds))).get();

  /// The MediaStore ids of the present songs on the albums of the songs with [mediaStoreIds],
  /// themselves included.
  Future<Set<int>> mediaStoreIdsOnAlbumsOf(Iterable<int> mediaStoreIds) async {
    final albums = selectOnly(songs)
      ..addColumns([songs.albumId])
      ..where(songs.mediaStoreId.isIn(mediaStoreIds) & songs.isMissing.equals(false));
    final query = selectOnly(songs)
      ..addColumns([songs.mediaStoreId])
      ..where(songs.albumId.isInQuery(albums) & songs.isMissing.equals(false));
    return {for (final row in await query.get()) row.read(songs.mediaStoreId)!};
  }

  /// The present song with [mediaStoreId], else one with this name and size (0: size not known).
  Future<Song?> presentSongOfFile({
    required int? mediaStoreId,
    required String fileName,
    required int sizeBytes,
  }) async {
    Future<Song?> first(Expression<bool> Function(Songs s) isFile) =>
        (select(songs)
              ..where((s) => isFile(s) & s.isMissing.equals(false))
              ..limit(1))
            .getSingleOrNull();
    if (mediaStoreId != null) {
      final song = await first((s) => s.mediaStoreId.equals(mediaStoreId));
      if (song != null) return song;
    }
    if (fileName.isEmpty || sizeBytes <= 0) return null;
    return first((s) => s.fileName.equals(fileName) & s.sizeBytes.equals(sizeBytes));
  }

  /// Present songs longer than [minDurationMs] (the long files that can be mixes).
  Future<List<Song>> presentSongsLongerThan(int minDurationMs) => (select(
    songs,
  )..where((s) => s.durationMs.isBiggerThanValue(minDurationMs) & s.isMissing.equals(false))).get();

  /// The rows of [songIds] whose files are present (missing and deleted songs left out).
  Future<List<Song>> presentSongsByIds(Iterable<int> songIds) =>
      (select(songs)..where((s) => s.id.isIn(songIds) & s.isMissing.equals(false))).get();

  /// Ids of the songs whose files are gone (a rescan) or deleted from the phone.
  Future<Set<int>> missingSongIds() async {
    final query = selectOnly(songs)
      ..addColumns([songs.id])
      ..where(songs.isMissing.equals(true));
    return {for (final row in await query.get()) row.read(songs.id)!};
  }

  Future<int> presentSongCount() async {
    final count = songs.id.count();
    final query = selectOnly(songs)
      ..addColumns([count])
      ..where(songs.isMissing.equals(false));
    return (await query.getSingle()).read(count) ?? 0;
  }

  /// Each folder path that present songs lie in, once.
  Future<List<String>> presentRelativePaths() async {
    final query = selectOnly(songs, distinct: true)
      ..addColumns([songs.relativePath])
      ..where(songs.isMissing.equals(false));
    return [for (final row in await query.get()) row.read(songs.relativePath)!];
  }

  /// Applies a library sync in one transaction. The songs of [staleResultIds] lose their analysis,
  /// chords and lyric shifts, those of [staleFixIds] the user's tag corrections, those of [trimmedIds] their
  /// chords and what [trimmedSongAnalysis] says.
  Future<void> applySync({
    required List<SongsCompanion> inserts,
    required Map<int, SongsCompanion> updatesById,
    required List<int> missingIds,
    Set<int> staleResultIds = const {},
    Set<int> staleFixIds = const {},
    Set<int> trimmedIds = const {},
  }) {
    final db = attachedDatabase;
    return transaction(() async {
      await batch((b) {
        b.insertAll(songs, inserts);
        for (final entry in updatesById.entries) {
          b.update(songs, entry.value, where: (s) => s.id.equals(entry.key));
        }
        if (missingIds.isNotEmpty) {
          b.update(
            songs,
            const SongsCompanion(isMissing: Value(true)),
            where: (s) => s.id.isIn(missingIds),
          );
        }
        for (final id in staleResultIds) {
          b.deleteWhere(db.songAnalysis, (row) => row.songId.equals(id));
          b.deleteWhere(db.songChordResults, (row) => row.songId.equals(id));
          b.deleteWhere(db.songLyricShifts, (row) => row.songId.equals(id));
        }
        for (final id in trimmedIds) {
          b.update(db.songAnalysis, trimmedSongAnalysis, where: (row) => row.songId.equals(id));
          b.deleteWhere(db.songChordResults, (row) => row.songId.equals(id));
        }
        for (final id in staleFixIds) {
          b.deleteWhere(db.labelFixes, (row) => row.songId.equals(id));
          b.deleteWhere(db.tagFamilyFixes, (row) => row.songId.equals(id));
        }
      });
    });
  }

  /// Writes new columns into existing song rows in one transaction (the tag editor's saved
  /// songs), so lists show the new tags at once.
  Future<void> updateSongRows(Map<int, SongsCompanion> rowsBySongId) => batch((b) {
    for (final MapEntry(key: songId, value: row) in rowsBySongId.entries) {
      b.update(songs, row, where: (s) => s.id.equals(songId));
    }
  });

  /// Hides or shows songs in every list at once (Delete from phone and its Undo), through the
  /// same `isMissing` flag a rescan sets for a file that is gone. Their playlist entries,
  /// favourites, ratings and plays stay, so Undo brings everything back.
  Future<void> setSongsMissing(Iterable<int> songIds, {required bool isMissing}) => (update(
    songs,
  )..where((s) => s.id.isIn(songIds))).write(SongsCompanion(isMissing: Value(isMissing)));

  // Music folders.

  Future<List<MusicFolder>> pickedMusicFolders() =>
      (select(musicFolders)..orderBy([(f) => OrderingTerm.asc(f.path)])).get();

  /// Replaces the picked folders with [folders] in one transaction.
  Future<void> replaceMusicFolders(List<MusicFoldersCompanion> folders) {
    return transaction(() async {
      await delete(musicFolders).go();
      await batch((b) => b.insertAll(musicFolders, folders));
    });
  }
}
