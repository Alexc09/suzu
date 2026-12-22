import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/clock.dart' as core;
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/home/home_host.dart';
import 'package:music_player/features/home/home_view_model.dart';
import 'package:music_player/features/mixes/mixes_view_model.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../data/test_kit.dart';
import '../home/home_test_kit.dart';

class _Clock implements core.Clock {
  @override
  DateTime now() => _now;
}

final _now = DateTime(2026, 6, 20, 15);

/// "On Home now" on All mixes lists the mixes Home shows, with the same reason, also after the user
/// played long mixes, which Home does not count as listening.
void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late List<int> ids;

  setUp(() async {
    db = inMemoryDatabase();
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(FixedClock(_now).asClock),
        core.clockProvider.overrideWithValue(_Clock()),
        aiEnabledProvider.overrideWithValue(true),
        homeHostProvider.overrideWithValue(FakeHomeHost()),
        libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
        sharedSettingsStoreProvider.overrideWithValue(InMemorySettingsStore({})),
      ],
    );
    final random = Random(3);
    ids = await seedSongs(db, [
      for (var i = 1; i <= 64; i++)
        i == 8 || i == 16
            ? scannedSong(i, title: 'Study BGM $i', durationMs: 3000000)
            : scannedSong(i),
    ]);
    for (var i = 0; i < ids.length; i++) {
      await seedAnalysis(
        db,
        ids[i],
        embedding: axisEmbedding(i % 8, random, noise: 0.2),
        styles: i % 8 == 7 ? const [('Electronic---Ambient', 0.6)] : const [('Pop---K-pop', 0.6)],
      );
    }
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<T> once<T>(ProviderListenable<Future<T>> provider) async {
    final subscription = container.listen(provider, (_, _) {});
    final value = await subscription.read();
    subscription.close();
    return value;
  }

  for (final (name, playedLast) in [('a song', 9), ('a long mix', 7)]) {
    test('the same mixes and reason as Home after $name was played', () async {
      for (var first = 0; first < 7; first++) {
        await db.delete(db.playEvents).go();
        await seedPlay(db, ids[first], _now.subtract(const Duration(hours: 5)));
        // The long mixes were played by more different songs than the one song before them.
        for (final (hours, id) in [(3, ids[playedLast]), (2, ids[playedLast + 8])]) {
          await seedPlay(db, id, _now.subtract(Duration(hours: hours)));
        }
        container.invalidate(homeViewModelProvider);
        final home = await once(homeViewModelProvider.future);
        final page = await once(mixesViewModelProvider.future);
        expect(
          [for (final mix in page.onHome) mix.mixIndex],
          [for (final row in home.mixRows) row.mixIndex],
          reason: 'song $first first',
        );
        expect(page.reason.recentStyle, home.recentStyle, reason: 'song $first first');
      }
    });
  }
}
