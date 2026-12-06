import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/mixes/mixes_view_model.dart';

import '../../data/test_kit.dart';

/// A song deleted from the phone (marked missing) leaves its sound mix at once, and comes back
/// with Undo, without rebuilding the mixes.
void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late List<int> ids;

  setUp(() async {
    db = inMemoryDatabase();
    ids = await seedSongs(db, [
      for (var i = 0; i < 18; i++) scannedSong(i + 1, title: 'Made-up Tune ${i + 1}'),
    ]);
    final random = Random(5);
    for (var i = 0; i < ids.length; i++) {
      await seedAnalysis(db, ids[i], embedding: axisEmbedding(i ~/ 6, random, noise: 0.4));
    }
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(FixedClock(DateTime(2026, 3, 1, 15)).asClock),
        tuningProvider.overrideWithValue(const Tuning(mixes: MixTuning(mixCount: 3))),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<void> setMissing(List<int> songIds, bool isMissing) async {
    await container.read(libraryRepositoryProvider).setSongsMissing(songIds, isMissing: isMissing);
    await Future<void>.delayed(const Duration(milliseconds: 30));
  }

  test('a deleted song leaves the mixes and the mix page, and comes back after Undo', () async {
    // Kept alive the way the pages keep them, so only a songs change can make them load again.
    container.listen(mixesViewModelProvider, (_, _) {});
    final mixes = await container.read(mixesViewModelProvider.future);
    final mix = [...mixes.onHome, ...mixes.others].first;
    final gone = mix.songIds.first;
    container.listen(soundMixSongsProvider(mix.mixIndex), (_, _) {});
    Future<List<int>> pageSongIds() async => [
      for (final song in await container.read(soundMixSongsProvider(mix.mixIndex).future)) song.id,
    ];
    Future<MixView?> mixNow() async =>
        (await container.read(mixesViewModelProvider.future)).mix(mix.mixIndex);
    expect(await pageSongIds(), contains(gone));

    await setMissing([gone], true);
    final hidden = (await mixNow())!;
    expect(hidden.songIds, isNot(contains(gone)));
    expect(hidden.songIds, hasLength(mix.songIds.length - 1));
    expect([for (final s in hidden.exampleSongs) s.id], isNot(contains(gone)));
    expect((await container.read(mixesViewModelProvider.future)).groupedSongCount, ids.length - 1);
    expect(await pageSongIds(), isNot(contains(gone)));

    await setMissing([gone], false);
    expect((await mixNow())!.songIds, mix.songIds);
    expect(await pageSongIds(), mix.songIds);
  });
}
