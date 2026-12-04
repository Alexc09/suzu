import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../database/tables.dart';

part 'song_queries.g.dart';

/// The few columns the saved-tag importer needs to match songs.
class SongFileKey {
  const SongFileKey({
    required this.songId,
    required this.relativePath,
    required this.fileName,
    required this.durationMs,
  });

  final int songId;
  final String relativePath;
  final String fileName;
  final int durationMs;
}

@DriftAccessor(tables: [Songs, MusicFolders])
class SongQueries extends DatabaseAccessor<AppDatabase>
    with _$SongQueriesMixin {
  SongQueries(super.attachedDatabase);

  /// Every song row, missing ones included (the library sync needs them all).
  Future<List<Song>> allSongs() => select(songs).get();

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

  Future<List<Song>> songsByIds(Iterable<int> songIds) =>
      (select(songs)..where((s) => s.id.isIn(songIds))).get();

  Future<int> presentSongCount() async {
    final count = songs.id.count();
    final query = selectOnly(songs)
      ..addColumns([count])
      ..where(songs.isMissing.equals(false));
    return (await query.getSingle()).read(count) ?? 0;
  }

  /// Path keys of present songs, for matching saved tags.
  Future<List<SongFileKey>> presentSongFileKeys() async {
    final query = selectOnly(songs)
      ..addColumns([
        songs.id,
        songs.relativePath,
        songs.fileName,
        songs.durationMs,
      ])
      ..where(songs.isMissing.equals(false));
    final rows = await query.get();
    return [
      for (final row in rows)
        SongFileKey(
          songId: row.read(songs.id)!,
          relativePath: row.read(songs.relativePath)!,
          fileName: row.read(songs.fileName)!,
          durationMs: row.read(songs.durationMs)!,
        ),
    ];
  }

  /// Applies a library sync in one transaction.
  Future<void> applySync({
    required List<SongsCompanion> inserts,
    required Map<int, SongsCompanion> updatesById,
    required List<int> missingIds,
  }) {
    return transaction(() async {
      await batch((b) {
        b.insertAll(songs, inserts);
        for (final entry in updatesById.entries) {
          b.update(songs, entry.value,
              where: (s) => s.id.equals(entry.key));
        }
        if (missingIds.isNotEmpty) {
          b.update(songs, const SongsCompanion(isMissing: Value(true)),
              where: (s) => s.id.isIn(missingIds));
        }
      });
    });
  }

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
