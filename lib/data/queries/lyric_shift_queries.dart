import 'package:drift/drift.dart';

import '../database/app_database.dart';

/// Reads and writes of `song_lyric_shifts`.
extension LyricShiftQueries on AppDatabase {
  /// How far the lyrics with [timesKey] of the song are to be moved; 0 when nothing was cut.
  Future<int> lyricShiftOf(int songId, String timesKey) async {
    final row = await (select(
      songLyricShifts,
    )..where((row) => row.songId.equals(songId) & row.timesKey.equals(timesKey))).getSingleOrNull();
    return row?.shiftMs ?? 0;
  }

  /// [cutMs] more were cut off the song's start. It has the lyrics with [timesKeys] now; those it had
  /// at an earlier cut count too, as they can come back.
  Future<void> addLyricShift(int songId, Set<String> timesKeys, int cutMs) => transaction(() async {
    final earlier = await (select(
      songLyricShifts,
    )..where((row) => row.songId.equals(songId))).get();
    final shiftByKey = {
      for (final key in timesKeys) key: cutMs,
      for (final row in earlier) row.timesKey: row.shiftMs + cutMs,
    };
    await batch(
      (batch) => batch.insertAllOnConflictUpdate(songLyricShifts, [
        for (final MapEntry(:key, :value) in shiftByKey.entries)
          SongLyricShiftsCompanion.insert(songId: songId, timesKey: key, shiftMs: value),
      ]),
    );
  });

  /// Takes over the shifts of a backup. They are about the file, not a choice of the user: a song
  /// with shifts of its own keeps them, and one with another length than in the backup (more than
  /// [toleranceMs] apart) is not the cut file.
  Future<void> fillInLyricShifts(
    List<({int songId, int songDurationMs, String timesKey, int shiftMs})> shifts, {
    required int toleranceMs,
  }) async {
    if (shifts.isEmpty) return;
    final known = {for (final row in await select(songLyricShifts).get()) row.songId};
    final lengths = selectOnly(songs)..addColumns([songs.id, songs.durationMs]);
    final lengthById = {
      for (final row in await lengths.get()) row.read(songs.id)!: row.read(songs.durationMs)!,
    };
    bool isSameFile(int songId, int durationMs) =>
        ((lengthById[songId] ?? 0) - durationMs).abs() <= toleranceMs;
    await batch(
      (batch) => batch.insertAll(songLyricShifts, [
        for (final shift in shifts)
          if (!known.contains(shift.songId) && isSameFile(shift.songId, shift.songDurationMs))
            SongLyricShiftsCompanion.insert(
              songId: shift.songId,
              timesKey: shift.timesKey,
              shiftMs: shift.shiftMs,
            ),
      ], mode: InsertMode.insertOrIgnore),
    );
  }
}
