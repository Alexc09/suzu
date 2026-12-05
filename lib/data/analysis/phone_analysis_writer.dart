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
    this.notFiniteMediaStoreIds = const [],
  });

  /// Songs that got their on-phone tags, or a fill-in of language or BPM/key.
  final int savedCount;

  /// Songs skipped because they have imported tags (imported tags are kept).
  final int keptImportedCount;

  /// Results for songs no longer in the library (removed or missing since they were queued).
  final int unknownSongCount;

  /// Songs whose tags hold NaN or infinite values (a broken decode). Not saved, so the song
  /// keeps no tags and is analysed again; the rest of the batch is saved.
  final List<int> notFiniteMediaStoreIds;
}

/// Saves songs analysed on the phone as `song_analysis` rows with `source = phone`, in one
/// batch. The same columns as the saved-tags importer, plus which detector made the language and
/// BPM/key. A fill-in (no tags) updates only the parts it worked out, on the song's phone row.
/// Tags with NaN or infinite values are left out, so one broken song never fails the batch.
/// Songs with imported tags keep them. The user's fixes live in their own tables, so they always
/// win.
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
    final fillIns = <int, SongAnalysisCompanion>{};
    final notFinite = <int>[];
    for (final song in analysed) {
      final match = songs[song.mediaStoreId];
      final result = song.result;
      if (result != null && !result.hasOnlyFiniteValues) {
        notFinite.add(song.mediaStoreId);
      } else if (match == null) {
        unknown++;
      } else if (match.source == AnalysisSource.imported) {
        keptImported++;
      } else if (result != null) {
        rows.add(_row(match.songId, result, song.extras, now));
      } else if (match.source == AnalysisSource.phone) {
        fillIns[match.songId] = _extras(song.extras);
      } else {
        // A fill-in for a song whose row is gone (removed meanwhile): nothing to fill in.
        unknown++;
      }
    }
    await _db.transaction(() async {
      await _db.analysisQueries.upsertAll(rows);
      await _db.analysisQueries.updateAll(fillIns);
    });
    return PhoneAnalysisWriteReport(
      savedCount: rows.length + fillIns.length,
      keptImportedCount: keptImported,
      unknownSongCount: unknown,
      notFiniteMediaStoreIds: notFinite,
    );
  }

  /// The parts a detector worked out (version above 0); other parts stay as they are.
  SongAnalysisCompanion _extras(SongExtras extras) {
    final hasLanguage = extras.languageVersion > 0;
    final hasTempoKey = extras.tempoKeyVersion > 0;
    return SongAnalysisCompanion(
      languageVersion: hasLanguage
          ? Value(extras.languageVersion)
          : const Value.absent(),
      languageCode: hasLanguage
          ? Value(extras.languageCode)
          : const Value.absent(),
      languageProbability: hasLanguage
          ? Value(extras.languageProbability)
          : const Value.absent(),
      tempoKeyVersion: hasTempoKey
          ? Value(extras.tempoKeyVersion)
          : const Value.absent(),
      bpm: hasTempoKey ? Value(extras.bpm) : const Value.absent(),
      bpmConfidence: hasTempoKey
          ? Value(extras.bpmConfidence)
          : const Value.absent(),
      musicalKey: hasTempoKey ? Value(extras.musicalKey) : const Value.absent(),
      keyStrength: hasTempoKey
          ? Value(extras.keyStrength)
          : const Value.absent(),
    );
  }

  SongAnalysisCompanion _row(
    int songId,
    SongAnalysisResult result,
    SongExtras extras,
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
      languageVersion: Value(extras.languageVersion),
      languageCode: Value(extras.languageCode),
      languageProbability: Value(extras.languageProbability),
      tempoKeyVersion: Value(extras.tempoKeyVersion),
      bpm: Value(extras.bpm),
      bpmConfidence: Value(extras.bpmConfidence),
      musicalKey: Value(extras.musicalKey),
      keyStrength: Value(extras.keyStrength),
    );
  }
}
