import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/song_loudness_sync.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../data/test_kit.dart';

void main() {
  late AppDatabase db;
  late FakeSoundService sound;
  late ProviderContainer container;

  setUp(() {
    db = inMemoryDatabase();
    sound = FakeSoundService();
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        soundServiceProvider.overrideWithValue(sound),
      ],
    );
    addTearDown(() async {
      container.dispose();
      sound.dispose();
      await db.close();
    });
  });

  test('the player gets every measured loudness at the start', () async {
    final ids = await seedSongs(db, [scannedSong(1), scannedSong(2), scannedSong(3)]);
    await seedAnalysis(db, ids[0], embedding: Float32List(400), loudnessLufs: -24.5);
    await seedAnalysis(db, ids[1], embedding: Float32List(400));
    final mediaStoreId = (await db.select(db.songs).get()).first.mediaStoreId;

    container.read(songLoudnessSyncProvider);
    await pumpEventQueue();
    expect(sound.measuredLoudness, {mediaStoreId: -24.5});
  });

  /// Android rebuilt its index: the song keeps its row and loudness, under a new MediaStore id
  /// that the player's copy did not have (it then played at the assumed −14 LUFS, unlevelled).
  test('a song whose MediaStore id changed keeps its loudness in the player', () async {
    final ids = await seedSongs(db, [scannedSong(1)]);
    await seedAnalysis(db, ids.single, embedding: Float32List(400), loudnessLufs: -24.5);
    container.read(songLoudnessSyncProvider);
    await pumpEventQueue();

    await (db.update(db.songs)..where((s) => s.id.equals(ids.single))).write(
      const SongsCompanion(mediaStoreId: Value(9001)),
    );
    await pumpEventQueue();
    expect(sound.measuredLoudness[9001], -24.5);
  });

  test('an id that went to a song without a loudness is forgotten in the player', () async {
    final ids = await seedSongs(db, [scannedSong(1), scannedSong(2)]);
    await seedAnalysis(db, ids[0], embedding: Float32List(400), loudnessLufs: -24.5);
    container.read(songLoudnessSyncProvider);
    await pumpEventQueue();

    await LibraryRepository(db, DateTime.now).applyScan([
      scannedSong(2, fileName: 'song 1.mp3', title: 'Song 1'),
      scannedSong(1, fileName: 'song 2.mp3', title: 'Song 2'),
    ]);
    await pumpEventQueue();
    expect(sound.measuredLoudness, {2: -24.5});
  });

  test('a new measurement goes over, and nothing is sent again when nothing changed', () async {
    final ids = await seedSongs(db, [scannedSong(1), scannedSong(2)]);
    await seedAnalysis(db, ids[0], embedding: Float32List(400), loudnessLufs: -20);
    container.read(songLoudnessSyncProvider);
    await pumpEventQueue();
    sound.measuredLoudness.clear();

    await (db.update(db.songAnalysis)..where((a) => a.songId.equals(ids[0]))).write(
      const SongAnalysisCompanion(loudnessLufs: Value(-21)),
    );
    await pumpEventQueue();
    expect(sound.measuredLoudness.values, [-21]);

    sound.measuredLoudness.clear();
    await (db.update(db.songs)..where((s) => s.id.equals(ids[1]))).write(
      const SongsCompanion(title: Value('Made-up new title')),
    );
    await pumpEventQueue();
    expect(sound.measuredLoudness, isEmpty);
  });

  test('a loudness that is gone from the database goes from the player', () async {
    final ids = await seedSongs(db, [scannedSong(1), scannedSong(2)]);
    await seedAnalysis(db, ids[0], embedding: Float32List(400), loudnessLufs: -20);
    await seedAnalysis(db, ids[1], embedding: Float32List(400), loudnessLufs: -10);
    container.read(songLoudnessSyncProvider);
    await pumpEventQueue();

    const gone = SongAnalysisCompanion(loudnessLufs: Value(null));
    sound.isLoudnessRefused = true;
    await db.analysisQueries.updateAll({ids[0]: gone});
    await pumpEventQueue();
    expect(sound.measuredLoudness, hasLength(2));

    // The next change tries again.
    sound.isLoudnessRefused = false;
    await container.read(songLoudnessSyncProvider).send();
    expect(sound.measuredLoudness.values, [-10]);
  });
}
