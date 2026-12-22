import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/clock.dart' as core;
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/home/home_host.dart';
import 'package:music_player/features/home/home_view_model.dart';
import 'package:music_player/features/stats/stats_view_model.dart';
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

void main() {
  test('songs whose file is gone take no place on Home and Your stats', () async {
    final db = inMemoryDatabase();
    addTearDown(db.close);
    final ids = await seedSongs(db, [for (var i = 1; i <= 20; i++) scannedSong(i)]);
    // Songs 1 to 10: played last and 3 times. Songs 11 to 20: earlier, twice.
    for (final (i, id) in ids.indexed) {
      for (var n = 0; n < (i < 10 ? 3 : 2); n++) {
        await seedPlay(db, id, DateTime(2026, 3, i < 10 ? 12 : 10, 8 + n, i));
      }
    }
    final c = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => DateTime(2026, 3, 15, 15)),
        core.clockProvider.overrideWithValue(_Clock()),
        libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
        playerServiceProvider.overrideWithValue(
          FakePlayerService(periodicTimer: ManualTimers().create),
        ),
        homeHostProvider.overrideWithValue(FakeHomeHost()),
        aiEnabledProvider.overrideWithValue(false),
      ],
    );
    addTearDown(c.dispose);
    await c.read(libraryRepositoryProvider).setSongsMissing(ids.take(10), isMissing: true);
    c.listen(homeViewModelProvider, (_, _) {});
    c.listen(statsListeningProvider, (_, _) {});
    final home = await c.read(homeViewModelProvider.future);
    final stats = await c.read(statsListeningProvider.future);
    final counts = (home.recentlyPlayed.length, home.mostPlayed.length, stats.mostPlayed.length);
    expect(counts, (10, 10, 5));
  });

  test('Your stats still counts the listening when every played song is gone', () async {
    final db = inMemoryDatabase();
    addTearDown(db.close);
    final ids = await seedSongs(db, [scannedSong(1), scannedSong(2)]);
    await seedPlay(db, ids.first, DateTime(2026, 3, 12, 8));
    final c = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => DateTime(2026, 3, 15, 15)),
        core.clockProvider.overrideWithValue(_Clock()),
      ],
    );
    addTearDown(c.dispose);
    await c.read(libraryRepositoryProvider).setSongsMissing([ids.first], isMissing: true);
    c.listen(statsListeningProvider, (_, _) {});
    final stats = await c.read(statsListeningProvider.future);
    expect(stats.hasPlays, isTrue);
    expect(stats.mostPlayed, isEmpty);
    expect(stats.table.totalMs, greaterThan(0));
  });
}
