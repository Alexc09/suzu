import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/clock.dart' as core;
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/home/home_host.dart';
import 'package:music_player/features/home/home_state.dart';
import 'package:music_player/features/home/home_view_model.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../data/test_kit.dart';
import '../../platform/platform_test_kit.dart';
import 'home_test_kit.dart';

/// A song deleted from the phone (marked missing) leaves every Home row at once, and comes back
/// with Undo.
void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late List<int> ids;
  final clock = FixedClock(DateTime(2026, 3, 15, 15));

  setUp(() async {
    db = inMemoryDatabase();
    ids = await seedSongs(db, [
      for (var i = 0; i < 18; i++) scannedSong(i + 1, title: 'Made-up Tune ${i + 1}'),
    ]);
    final random = Random(9);
    for (var i = 0; i < ids.length; i++) {
      await seedAnalysis(db, ids[i], embedding: axisEmbedding(i ~/ 6, random, noise: 0.4));
    }
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(clock.asClock),
        core.clockProvider.overrideWithValue(_CoreClock(clock)),
        tuningProvider.overrideWithValue(
          const Tuning(mixes: MixTuning(mixCount: 3, homeMixCount: 3)),
        ),
        libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
        playerServiceProvider.overrideWithValue(
          FakePlayerService(periodicTimer: ManualTimers().create),
        ),
        homeHostProvider.overrideWithValue(FakeHomeHost()),
        aiEnabledProvider.overrideWithValue(true),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<HomeState> home() => container.read(homeViewModelProvider.future);

  Future<void> setMissing(List<int> songIds, bool isMissing) async {
    await container.read(libraryRepositoryProvider).setSongsMissing(songIds, isMissing: isMissing);
    await Future<void>.delayed(const Duration(milliseconds: 30));
  }

  Set<int> shownIds(HomeState state) => {
    for (final s in state.recentlyPlayed) s.id,
    for (final s in state.favourites) s.id,
    for (final played in state.mostPlayed) played.song.id,
    for (final row in state.mixRows)
      for (final s in row.songs) s.id,
    ...?state.moreLikeRow?.songs.map((s) => s.id),
  };

  test('deleted songs leave Home and come back after Undo', () async {
    final played = ids[0];
    await container.read(favouritesRepositoryProvider).addFavourite(played);
    await seedPlay(db, played, DateTime(2026, 3, 15, 9));
    container.listen(homeViewModelProvider, (_, _) {});
    final before = await home();
    expect(before.recentlyPlayed.map((s) => s.id), [played]);
    expect(before.favouriteCount, 1);
    // A song in the strip of a mix Home shows (the mix of the played song is not shown).
    final mixRow = before.mixRows.first;
    final inMix = mixRow.songs.first.id;

    await setMissing([played, inMix], true);
    final hidden = await home();
    expect(shownIds(hidden), isNot(anyOf(contains(played), contains(inMix))));
    expect(hidden.recentlyPlayed, isEmpty);
    expect(hidden.favourites, isEmpty);
    expect(hidden.favouriteCount, 0);
    expect(hidden.songCount, ids.length - 2);
    expect(
      hidden.mixRows.singleWhere((row) => row.mixIndex == mixRow.mixIndex).songCount,
      mixRow.songCount - 1,
    );

    await setMissing([played, inMix], false);
    final back = await home();
    expect(back.recentlyPlayed.map((s) => s.id), [played]);
    expect(back.favourites.map((s) => s.id), [played]);
    expect(back.favouriteCount, 1);
    expect(back.mixRows.first.songs.map((s) => s.id), contains(inMix));
  });
}

class _CoreClock implements core.Clock {
  _CoreClock(this._clock);

  final FixedClock _clock;

  @override
  DateTime now() => _clock.now;
}
