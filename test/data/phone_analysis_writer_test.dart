import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/analysis/phone_analysis_writer.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/platform/models.dart';

import '../app/analysis_job_controller_test.dart' show nanResult, phoneResult;
import 'test_kit.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = inMemoryDatabase());
  tearDown(() => db.close());

  test(
    'writes phone rows, keeps imported tags and ignores songs that are gone',
    () async {
      final ids = await seedSongs(db, [
        scannedSong(1),
        scannedSong(2),
        scannedSong(3),
      ]);
      await seedAnalysis(
        db,
        ids[1],
        embedding: axisEmbedding(0, Random(1)),
        styles: [('Rock---Punk', 0.9)],
      );
      await markMissing(db, [ids[2]]);
      final writer = PhoneAnalysisWriter(
        db,
        FixedClock(DateTime(2026, 12, 5)).asClock,
      );

      final report = await writer.write([
        for (final id in [1, 2, 3, 99])
          PhoneAnalysis(mediaStoreId: id, result: phoneResult('Pop---K-pop')),
      ]);

      expect(report.savedCount, 1);
      expect(report.keptImportedCount, 1);
      expect(report.unknownSongCount, 2);
      final phone = (await db.analysisQueries.analysisFor(ids[0]))!;
      expect(phone.source, AnalysisSource.phone);
      expect(
        [phone.style1, phone.style2, phone.style3],
        ['Pop---K-pop', 'Rock---Indie Rock', null],
      );
      expect(phone.embedding.length, 1280 * 4);
      final imported = (await db.analysisQueries.analysisFor(ids[1]))!;
      expect(imported.source, AnalysisSource.imported);
      expect(imported.style1, 'Rock---Punk');
    },
  );

  test(
    'tags with NaN values are left out and reported; the rest of the batch is saved',
    () async {
      final ids = await seedSongs(db, [scannedSong(1), scannedSong(2)]);
      final writer = PhoneAnalysisWriter(
        db,
        FixedClock(DateTime(2026, 12, 5)).asClock,
      );

      final report = await writer.write([
        PhoneAnalysis(mediaStoreId: 1, result: phoneResult('Pop---K-pop')),
        PhoneAnalysis(mediaStoreId: 2, result: nanResult()),
      ]);

      expect(report.savedCount, 1);
      expect(report.notFiniteMediaStoreIds, [2]);
      expect(await db.analysisQueries.analysisFor(ids[0]), isNotNull);
      expect(await db.analysisQueries.analysisFor(ids[1]), isNull);
    },
  );

  test('one NaN anywhere makes tags unusable', () {
    expect(phoneResult('Pop---K-pop').hasOnlyFiniteValues, isTrue);
    expect(nanResult().hasOnlyFiniteValues, isFalse);
    final good = phoneResult('Pop---K-pop');
    final oneNaNInstrument = SongAnalysisResult(
      embeddingBytes: good.embeddingBytes,
      styles: good.styles,
      hasVocals: good.hasVocals,
      voiceProbability: good.voiceProbability,
      danceability: good.danceability,
      moodHappy: good.moodHappy,
      moodSad: good.moodSad,
      moodRelaxed: good.moodRelaxed,
      moodAggressive: good.moodAggressive,
      party: good.party,
      acoustic: good.acoustic,
      electronic: good.electronic,
      instrumentScores: const {'piano': 0.97, 'drums': double.nan},
      timings: good.timings,
    );
    expect(oneNaNInstrument.hasOnlyFiniteValues, isFalse);
    final embedding = Float32List(1280)..[700] = double.infinity;
    final oneInfiniteEmbeddingValue = SongAnalysisResult(
      embeddingBytes: embedding.buffer.asUint8List(),
      styles: good.styles,
      hasVocals: good.hasVocals,
      voiceProbability: good.voiceProbability,
      danceability: good.danceability,
      moodHappy: good.moodHappy,
      moodSad: good.moodSad,
      moodRelaxed: good.moodRelaxed,
      moodAggressive: good.moodAggressive,
      party: good.party,
      acoustic: good.acoustic,
      electronic: good.electronic,
      instrumentScores: good.instrumentScores,
      timings: good.timings,
    );
    expect(oneInfiniteEmbeddingValue.hasOnlyFiniteValues, isFalse);
  });

  test('a song analysed again on the phone gets the new tags', () async {
    final ids = await seedSongs(db, [scannedSong(1)]);
    final writer = PhoneAnalysisWriter(
      db,
      FixedClock(DateTime(2026, 12, 5)).asClock,
    );
    await writer.write([
      PhoneAnalysis(mediaStoreId: 1, result: phoneResult('Pop---K-pop')),
    ]);
    await writer.write([
      PhoneAnalysis(mediaStoreId: 1, result: phoneResult('Jazz---Fusion')),
    ]);
    expect(
      (await db.analysisQueries.analysisFor(ids[0]))!.style1,
      'Jazz---Fusion',
    );
  });

  test('a full analysis gives a song without a length its own, and no other song', () async {
    final ids = await seedSongs(db, [
      scannedSong(1, durationMs: 0),
      scannedSong(2, durationMs: 200000),
      scannedSong(3, durationMs: 0),
      scannedSong(4, durationMs: 0),
    ]);
    await PhoneAnalysisWriter(db, FixedClock(DateTime(2026, 12, 22)).asClock).write([
      for (final id in [1, 2]) PhoneAnalysis(mediaStoreId: id, result: phoneResult('Pop---K-pop')),
      PhoneAnalysis(mediaStoreId: 3, result: nanResult()),
      const PhoneAnalysis(
        mediaStoreId: 4,
        result: null,
        extras: SongExtras(loudnessVersion: 1, loudnessLufs: -7),
      ),
    ]);
    final lengthById = {
      for (final song in await db.songQueries.songsByIds(ids)) song.id: song.durationMs,
    };
    expect([for (final id in ids) lengthById[id]], [240000, 200000, 0, 0]);
  });

  group('loudness', () {
    late PhoneAnalysisWriter writer;

    setUp(
      () => writer = PhoneAnalysisWriter(
        db,
        FixedClock(DateTime(2026, 12, 5)).asClock,
      ),
    );

    test('a full analysis saves the loudness with the meter version', () async {
      final ids = await seedSongs(db, [scannedSong(1), scannedSong(2)]);
      await writer.write([
        PhoneAnalysis(
          mediaStoreId: 1,
          result: phoneResult('Pop---K-pop'),
          extras: const SongExtras(loudnessVersion: 1, loudnessLufs: -8.5),
        ),
        PhoneAnalysis(mediaStoreId: 2, result: phoneResult('Pop---K-pop')),
      ]);
      final measured = (await db.analysisQueries.analysisFor(ids[0]))!;
      expect(measured.loudnessVersion, 1);
      expect(measured.loudnessLufs, -8.5);
      final unmeasured = (await db.analysisQueries.analysisFor(ids[1]))!;
      expect(unmeasured.loudnessVersion, 0);
      expect(unmeasured.loudnessLufs, isNull);
    });

    test(
      'a loudness fill-in on an imported row saves only the loudness and keeps the tags',
      () async {
        final ids = await seedSongs(db, [scannedSong(1), scannedSong(2)]);
        await seedAnalysis(
          db,
          ids[0],
          embedding: axisEmbedding(0, Random(1)),
          styles: [('Rock---Punk', 0.9)],
          bpm: 120,
        );
        await seedAnalysis(
          db,
          ids[1],
          embedding: axisEmbedding(1, Random(2)),
          source: AnalysisSource.phone,
        );

        final report = await writer.write([
          const PhoneAnalysis(
            mediaStoreId: 1,
            result: null,
            extras: SongExtras(loudnessVersion: 1, loudnessLufs: -12.25),
          ),
          const PhoneAnalysis(
            mediaStoreId: 2,
            result: null,
            extras: SongExtras(loudnessVersion: 1, loudnessLufs: -7.0),
          ),
        ]);

        expect(report.savedCount, 2);
        expect(report.keptImportedCount, 0);
        final imported = (await db.analysisQueries.analysisFor(ids[0]))!;
        expect(imported.source, AnalysisSource.imported);
        expect(imported.style1, 'Rock---Punk');
        expect(imported.bpm, 120);
        expect(imported.languageCode, 'ko');
        expect(imported.loudnessVersion, 1);
        expect(imported.loudnessLufs, -12.25);
        final phone = (await db.analysisQueries.analysisFor(ids[1]))!;
        expect(phone.loudnessLufs, -7.0);
        expect(phone.style1, 'Pop---K-pop');
      },
    );

    test(
      'a full analysis of an imported song keeps its tags but saves the loudness',
      () async {
        final ids = await seedSongs(db, [scannedSong(1)]);
        await seedAnalysis(
          db,
          ids[0],
          embedding: axisEmbedding(0, Random(1)),
          styles: [('Rock---Punk', 0.9)],
        );

        final report = await writer.write([
          PhoneAnalysis(
            mediaStoreId: 1,
            result: phoneResult('Pop---K-pop'),
            extras: const SongExtras(loudnessVersion: 1, loudnessLufs: -10.0),
          ),
        ]);

        expect(report.keptImportedCount, 1);
        final row = (await db.analysisQueries.analysisFor(ids[0]))!;
        expect(row.source, AnalysisSource.imported);
        expect(row.style1, 'Rock---Punk');
        expect(row.loudnessLufs, -10.0);
      },
    );

    test(
      'a silent or failed measurement saves the version with no loudness, and NaN is never saved',
      () async {
        final ids = await seedSongs(db, [scannedSong(1), scannedSong(2)]);
        for (final (i, id) in ids.indexed) {
          await seedAnalysis(
            db,
            id,
            embedding: axisEmbedding(i, Random(i)),
            source: AnalysisSource.phone,
          );
        }

        await writer.write([
          const PhoneAnalysis(
            mediaStoreId: 1,
            result: null,
            extras: SongExtras(loudnessVersion: 1),
          ),
          const PhoneAnalysis(
            mediaStoreId: 2,
            result: null,
            extras: SongExtras(loudnessVersion: 1, loudnessLufs: double.nan),
          ),
        ]);

        for (final id in ids) {
          final row = (await db.analysisQueries.analysisFor(id))!;
          expect(row.loudnessVersion, 1);
          expect(row.loudnessLufs, isNull);
        }
      },
    );

    test('a fill-in of another part leaves the loudness as it is', () async {
      final ids = await seedSongs(db, [scannedSong(1)]);
      await seedAnalysis(
        db,
        ids[0],
        embedding: axisEmbedding(0, Random(1)),
        source: AnalysisSource.phone,
      );
      await writer.write([
        const PhoneAnalysis(
          mediaStoreId: 1,
          result: null,
          extras: SongExtras(loudnessVersion: 1, loudnessLufs: -9.0),
        ),
      ]);
      await writer.write([
        const PhoneAnalysis(
          mediaStoreId: 1,
          result: null,
          extras: SongExtras(tempoKeyVersion: 1, bpm: 100),
        ),
      ]);
      final row = (await db.analysisQueries.analysisFor(ids[0]))!;
      expect(row.loudnessLufs, -9.0);
      expect(row.bpm, 100);
    });
  });

  group('a tempo and key that cannot be true', () {
    late PhoneAnalysisWriter writer;
    setUp(() => writer = PhoneAnalysisWriter(db, FixedClock(DateTime(2026, 12, 22)).asClock));

    /// The saved tempo and key of a song analysed on the phone with this answer of the detector.
    Future<(double?, double?, String?, double?)> saved(
      double bpm,
      double confidence,
      String key,
      double strength, {
      double? loudness,
    }) async {
      final ids = await seedSongs(db, [scannedSong(1)]);
      await writer.write([
        PhoneAnalysis(
          mediaStoreId: 1,
          result: phoneResult('Pop---K-pop'),
          extras: SongExtras(
            tempoKeyVersion: 1,
            bpm: bpm,
            bpmConfidence: confidence,
            musicalKey: key,
            keyStrength: strength,
            loudnessVersion: loudness == null ? 0 : 1,
            loudnessLufs: loudness,
          ),
        ),
      ]);
      final row = (await db.analysisQueries.analysisFor(ids[0]))!;
      return (row.bpm, row.bpmConfidence, row.musicalKey, row.keyStrength);
    }

    // The numbers are what libtempokey answers for such sounds.
    test('silence is saved without tempo and key', () async {
      expect(await saved(738.277, 5, 'A minor', 0), (null, null, null, null));
    });

    test(
      'one click in silence has no tempo; its key stays and it is not asked for again',
      () async {
        expect(await saved(738.277, 1.3953, 'G major', 0.8441, loudness: -40.3), (
          null,
          null,
          'G major',
          0.8441,
        ));
        expect(await db.analysisQueries.presentPhoneMediaStoreIdsNeedingTempoKey(1), isEmpty);
      },
    );

    test('a hi-hat alone has a tempo and no key', () async {
      expect(await saved(110.11, 2.2328, 'A minor', 0, loudness: -31.7), (
        110.11,
        2.2328,
        null,
        null,
      ));
      expect(await db.analysisQueries.presentPhoneMediaStoreIdsNeedingTempoKey(1), isEmpty);
    });

    test('a normal song and a very quiet one keep exactly what the detector said', () async {
      expect(await saved(178.2056, 3.5337, 'C major', 0.8679, loudness: -21.8), (
        178.2056,
        3.5337,
        'C major',
        0.8679,
      ));
      expect(await saved(120.0245, 3.9789, 'E minor', 0.5984), (
        120.0245,
        3.9789,
        'E minor',
        0.5984,
      ));
    });
  });
}
