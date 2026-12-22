import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/song_tempo_sync.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/logic/long_mix.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../data/test_kit.dart';

void main() {
  test('the player gets every tempo, the user\'s own first, and again when one changes', () async {
    final db = inMemoryDatabase();
    final sound = FakeSoundService();
    final container = ProviderContainer(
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
    final ids = await seedSongs(db, [scannedSong(1), scannedSong(2), scannedSong(3)]);
    for (final id in ids.take(2)) {
      await seedAnalysis(db, id, embedding: Float32List(400), bpm: 120.5);
    }

    container.read(songTempoSyncProvider);
    await pumpEventQueue();
    final mediaStoreIds = sound.sentTempos.single.keys.toList();
    expect(sound.sentTempos.single.values, [120.5, 120.5]);

    Future<void> fix(LabelFixAction action, String? value) async {
      await db.labelQueries.insertFix(
        LabelFixesCompanion.insert(
          songId: Value(ids.first),
          field: LabelField.bpm,
          action: action,
          value: Value(value),
          createdAt: DateTime(2026),
        ),
      );
      await pumpEventQueue();
    }

    await fix(LabelFixAction.set, '90');
    expect(sound.sentTempos.last, {mediaStoreIds[0]: 90.0, mediaStoreIds[1]: 120.5});
    await fix(LabelFixAction.clear, null);
    expect(sound.sentTempos.last, {mediaStoreIds[1]: 120.5});
  });

  /// Android rebuilt its index: the song keeps its row and BPM, under a new MediaStore id. The
  /// player's copy is by MediaStore id, so the delay effect lost the beat until the next start.
  test('a song whose MediaStore id changed keeps its tempo in the player', () async {
    final db = inMemoryDatabase();
    final sound = FakeSoundService();
    final container = ProviderContainer(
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
    final ids = await seedSongs(db, [scannedSong(1)]);
    await seedAnalysis(db, ids.single, embedding: Float32List(400), bpm: 120.5);
    container.read(songTempoSyncProvider);
    await pumpEventQueue();

    await (db.update(db.songs)..where((s) => s.id.equals(ids.single))).write(
      const SongsCompanion(mediaStoreId: Value(9001)),
    );
    await pumpEventQueue();
    expect(sound.sentTempos.last, {9001: 120.5});
  });

  /// A long mix has no tempo of its own: Song info shows "Mix", so the delay effect takes its usual
  /// time and not the tempo of the ten minutes in the middle.
  test('a long mix sends no tempo, unless the user set one or says it is one piece', () async {
    final db = inMemoryDatabase();
    final sound = FakeSoundService();
    final container = ProviderContainer(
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
    const fiftyMinutesMs = 3000000;
    final ids = await seedSongs(db, [
      scannedSong(1),
      scannedSong(2, title: 'Study BGM', durationMs: fiftyMinutesMs),
      scannedSong(3, title: 'Symphony', durationMs: fiftyMinutesMs),
    ]);
    for (final id in ids) {
      await seedAnalysis(db, id, embedding: Float32List(400), bpm: 128);
    }
    container.read(songTempoSyncProvider);
    await pumpEventQueue();
    expect(sound.sentTempos.last, {1: 128.0, 3: 128.0});

    final labels = container.read(labelsRepositoryProvider);
    Future<int> fix(LabelField field, String value) async {
      final fixId = await labels.addFix(
        UserLabelFix(songId: ids[1], field: field, action: LabelFixAction.set, value: value),
      );
      await pumpEventQueue();
      return fixId;
    }

    final ownTempo = await fix(LabelField.bpm, '90');
    expect(sound.sentTempos.last, {1: 128.0, 2: 90.0, 3: 128.0});
    await labels.removeFix(ownTempo);
    await pumpEventQueue();
    expect(sound.sentTempos.last, {1: 128.0, 3: 128.0});

    await fix(LabelField.longFile, LongFileValue.onePiece);
    expect(sound.sentTempos.last, {1: 128.0, 2: 128.0, 3: 128.0});
  });
}
