import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/analysis/phone_analysis_writer.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/platform/models.dart';

import '../app/analysis_job_controller_test.dart' show phoneResult;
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
}
