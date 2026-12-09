import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/song_tempo_sync.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/database/enums.dart';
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
}
