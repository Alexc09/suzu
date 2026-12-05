import 'package:drift/drift.dart';

import '../../platform/models.dart';
import '../clock.dart';
import '../database/app_database.dart';
import '../logic/sound_instrument_tags.dart';

/// What one batch write did.
class PhoneAnalysisWriteReport {
  const PhoneAnalysisWriteReport({
    required this.savedCount,
    required this.keptImportedCount,
    required this.unknownSongCount,
  });

  /// Songs that got their on-phone tags.
  final int savedCount;

  /// Songs skipped because they have imported tags (imported tags are kept).
  final int keptImportedCount;

  /// Results for songs no longer in the library (removed or missing since they were queued).
  final int unknownSongCount;
}

/// Saves songs analysed on the phone as `song_analysis` rows with `source = phone`, in one
/// batch. The same columns as the saved-tags importer; language, BPM and key are not made on the
/// phone yet, so they stay empty ("not known"). Songs with imported tags keep them. The user's
/// fixes live in their own tables, so they always win.
class PhoneAnalysisWriter {
  PhoneAnalysisWriter(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  Future<PhoneAnalysisWriteReport> write(List<PhoneAnalysis> analysed) async {
    final songs = await _db.analysisQueries.presentSongsByMediaStoreIds([
      for (final song in analysed) song.mediaStoreId,
    ]);
    final now = _clock();
    var keptImported = 0;
    var unknown = 0;
    final rows = <SongAnalysisCompanion>[];
    for (final song in analysed) {
      final match = songs[song.mediaStoreId];
      if (match == null) {
        unknown++;
      } else if (match.source == AnalysisSource.imported) {
        keptImported++;
      } else {
        rows.add(_row(match.songId, song.result, now));
      }
    }
    await _db.analysisQueries.upsertAll(rows);
    return PhoneAnalysisWriteReport(
      savedCount: rows.length,
      keptImportedCount: keptImported,
      unknownSongCount: unknown,
    );
  }

  SongAnalysisCompanion _row(
    int songId,
    SongAnalysisResult result,
    DateTime now,
  ) {
    AnalysedStyle? style(int i) =>
        i < result.styles.length ? result.styles[i] : null;
    return SongAnalysisCompanion.insert(
      songId: Value(songId),
      source: AnalysisSource.phone,
      style1: Value(style(0)?.label),
      style1Score: Value(style(0)?.score),
      style2: Value(style(1)?.label),
      style2Score: Value(style(1)?.score),
      style3: Value(style(2)?.label),
      style3Score: Value(style(2)?.score),
      hasVocals: result.hasVocals,
      voiceProbability: result.voiceProbability,
      danceability: result.danceability,
      moodHappy: result.moodHappy,
      moodSad: result.moodSad,
      moodRelaxed: result.moodRelaxed,
      moodAggressive: result.moodAggressive,
      soundParty: Value(result.party),
      soundAcoustic: Value(result.acoustic),
      soundElectronic: Value(result.electronic),
      instrumentScoresJson: Value(
        encodeInstrumentScores(result.instrumentScores),
      ),
      embedding: result.embeddingBytes,
      analysedAt: now,
    );
  }
}
