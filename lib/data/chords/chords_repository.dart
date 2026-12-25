import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../platform/models.dart' show ChordModel, SongChords;
import '../clock.dart';
import '../database/app_database.dart';
import '../providers.dart';
import 'long_song_chords.dart';

/// The version of each model in this app. Raise one when that model gives better chords: songs with
/// an older result then count as not analysed.
const Map<ChordModel, int> chordModelVersions = {ChordModel.fast: 1, ChordModel.detailed: 1};

/// A rescan can read the same file's length a little differently. A trim may change it by no more
/// than that, so it deletes the song's chords itself.
const int _sameLengthToleranceMs = 1000;

/// Whether saved chords still count: made by this version of [model], for a song as long as it is
/// now.
bool isChordResultUsable(
  ChordModel model, {
  required int modelVersion,
  required int analysedDurationMs,
  required int songDurationMs,
}) =>
    modelVersion == chordModelVersions[model] &&
    (analysedDurationMs - songDurationMs).abs() <= _sameLengthToleranceMs;

/// [isChordResultUsable] in SQL, for the tables `song_chord_results` and `songs` under these names.
String usableChordResultSql({required String result, required String song}) {
  final versions = [
    for (final MapEntry(key: model, value: version) in chordModelVersions.entries)
      "WHEN '${model.name}' THEN $version",
  ].join(' ');
  return '($result.model_version = CASE $result.model $versions END '
      'AND abs($result.song_duration_ms - $song.duration_ms) <= $_sameLengthToleranceMs)';
}

/// The chords saved in the app's own data, for each song and model. Song files are never changed.
class ChordsRepository {
  ChordsRepository(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  /// Null while there is no result that fits the song and the model's version.
  Stream<SongChords?> watchChords(int songId, ChordModel model, {required int songDurationMs}) =>
      // Any song's new chords ask again; the same ones are not read again.
      _db.chordQueries.watch(songId, model).distinct().asyncMap((row) async {
        if (row == null ||
            !isChordResultUsable(
              model,
              modelVersion: row.modelVersion,
              analysedDurationMs: row.songDurationMs,
              songDurationMs: songDurationMs,
            )) {
          return null;
        }
        return chordsOfSavedText(row.chordsJson, model);
      });

  /// [songDurationMs]: the song's length when its analysis started.
  Future<void> save(int songId, SongChords chords, {required int songDurationMs}) =>
      saveAll([(songId: songId, chords: chords, songDurationMs: songDurationMs)]);

  /// [save] for several songs at once: whoever follows the chords hears of it once.
  Future<void> saveAll(List<({int songId, SongChords chords, int songDurationMs})> songs) async =>
      _db.chordQueries.saveAll([
        for (final song in songs)
          SongChordResultsCompanion.insert(
            songId: song.songId,
            model: song.chords.model,
            modelVersion: chordModelVersions[song.chords.model]!,
            songDurationMs: song.songDurationMs,
            chordsJson: await savedTextOf(song.chords),
            analysedAt: _clock(),
          ),
      ]);

  /// The user's pick for this song alone; null: it follows the setting.
  Stream<ChordModel?> watchPick(int songId) => _db.chordQueries.watchPick(songId);

  Future<ChordModel?> pickOf(int songId) => _db.chordQueries.pickOf(songId);

  Future<void> savePick(int songId, ChordModel model) => _db.chordQueries.savePick(songId, model);
}

final chordsRepositoryProvider = Provider<ChordsRepository>(
  (ref) => ChordsRepository(ref.watch(databaseProvider), ref.watch(clockProvider)),
);
