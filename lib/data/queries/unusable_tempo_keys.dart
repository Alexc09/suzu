import '../database/app_database.dart';

/// The tempos music can have, in BPM. The phone's detector looks for 40 to 208, but it always answers:
/// 738 for silence, 0 when it found fewer than two beats. The same range as `SongTempoStore` (Kotlin).
const double _slowestBpm = 20;
const double _fastestBpm = 400;

/// Takes the tempo and key that can't be true off the songs analysed on the phone (all of them, or
/// only [songIds]), so they count as not known:
/// - a tempo no music has, and any tempo of a silent song;
/// - a key of strength 0: the detector heard no pitch at all, and "A minor" is only its default.
///
/// Used for new results, results from a backup and, once, for the ones saved before this check.
/// Imported tags and the user's own corrections are never touched. A song left with neither is
/// tried once more by the analysis job, which then sees that it is silent.
Future<void> clearUnusableTempoKeys(AppDatabase db, {Iterable<int>? songIds}) async {
  final ofPhone =
      "source = '${AnalysisSource.phone.name}'"
      "${songIds == null ? '' : ' AND song_id IN (${songIds.join(', ')})'}";
  // The tempo first: its rule reads the key's strength.
  for (final change in [
    'SET bpm = NULL, bpm_confidence = NULL WHERE $ofPhone AND bpm IS NOT NULL AND '
        '(bpm NOT BETWEEN $_slowestBpm AND $_fastestBpm '
        'OR (key_strength <= 0 AND loudness_lufs IS NULL))',
    'SET musical_key = NULL, key_strength = NULL WHERE $ofPhone AND key_strength <= 0',
  ]) {
    await db.customUpdate('UPDATE song_analysis $change', updates: {db.songAnalysis});
  }
}
