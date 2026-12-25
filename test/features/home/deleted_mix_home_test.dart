import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/clock.dart' as core;
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/home/home_host.dart';
import 'package:music_player/features/home/home_view_model.dart';
import 'package:music_player/features/mixes/mixes_view_model.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../data/test_kit.dart';
import 'home_test_kit.dart';
import '../../platform/platform_test_kit.dart';

class _Clock implements core.Clock {
  @override
  DateTime now() => DateTime(2026, 3, 15, 15);
}

/// 4 mixes of [perMix] songs.
Future<ProviderContainer> _phone(int perMix) async {
  final db = inMemoryDatabase();
  addTearDown(db.close);
  final ids = await seedSongs(db, [
    for (var i = 0; i < 4 * perMix; i++) scannedSong(i + 1, title: 'Made-up Tune ${i + 1}'),
  ]);
  final random = Random(9);
  for (var i = 0; i < ids.length; i++) {
    await seedAnalysis(db, ids[i], embedding: axisEmbedding(i ~/ perMix, random, noise: 0.2));
  }
  final c = ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(db),
      clockProvider.overrideWithValue(() => DateTime(2026, 3, 15, 15)),
      core.clockProvider.overrideWithValue(_Clock()),
      tuningProvider.overrideWithValue(const Tuning(mixes: MixTuning(mixCount: 4))),
      libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
      playerServiceProvider.overrideWithValue(
        FakePlayerService(periodicTimer: ManualTimers().create),
      ),
      homeHostProvider.overrideWithValue(FakeHomeHost()),
      aiEnabledProvider.overrideWithValue(true),
    ],
  );
  addTearDown(c.dispose);
  c.listen(homeViewModelProvider, (_, _) {});
  c.listen(mixesViewModelProvider, (_, _) {});
  return c;
}

void main() {
  test('all songs of a mix on Home deleted: the count and the rows', () async {
    final c = await _phone(6);
    final before = await c.read(homeViewModelProvider.future);
    expect(before.mixCount, 4);
    final rows = before.mixRows.length;
    final gone = (await c.read(mixesViewModelProvider.future)).onHome.first.songIds;
    await c.read(libraryRepositoryProvider).setSongsMissing(gone, isMissing: true);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final home = await c.read(homeViewModelProvider.future);
    final page = await c.read(mixesViewModelProvider.future);
    expect(page.all.length, 3);
    expect(home.mixCount, page.all.length);
    expect(home.mixRows.length, rows);
  });

  test('the 16 most typical songs of a Home mix deleted: its row still has songs', () async {
    final c = await _phone(24);
    await c.read(homeViewModelProvider.future);
    final mix = (await c.read(mixesViewModelProvider.future)).onHome.first;
    await c.read(libraryRepositoryProvider).setSongsMissing({
      ...mix.songIds.take(16),
      for (final s in mix.exampleSongs) s.id,
    }, isMissing: true);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final row = (await c.read(
      homeViewModelProvider.future,
    )).mixRows.singleWhere((row) => row.mixIndex == mix.mixIndex);
    expect(row.songs, hasLength(min(8, row.songCount)));
    expect(row.names, isNotEmpty);
  });

  test('all songs of a hidden mix deleted: no other mix is hidden for it', () async {
    final c = await _phone(6);
    await c.read(homeViewModelProvider.future);
    final hidden = (await c.read(mixesViewModelProvider.future)).onHome.first;
    await c.read(homeViewModelProvider.notifier).hideMix(hidden.mixIndex);
    await c.read(libraryRepositoryProvider).setSongsMissing(hidden.songIds, isMissing: true);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final page = await c.read(mixesViewModelProvider.future);
    expect((page.all.length, page.hidden.length), (3, 0));
  });
}
