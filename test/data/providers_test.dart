import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/clock.dart' as core;
import 'package:music_player/data/providers.dart';

import 'test_kit.dart';

void main() {
  test('repositories use the overridden in-memory database and clock',
      () async {
    final db = inMemoryDatabase();
    final clock = FixedClock(DateTime(2026, 5, 1));
    final container = dataTestContainer(db, clock: clock.asClock);
    addTearDown(() async {
      container.dispose();
      await db.close();
    });

    expect(container.read(databaseProvider), same(db));
    final playlists = container.read(playlistRepositoryProvider);
    final id = await playlists.create('Mine');
    final created = (await db.playlistQueries.allPlaylists()).single;
    expect(created.id, id);
    expect(created.createdAt, DateTime(2026, 5, 1));
    expect(container.read(tuningProvider).mixes.mixCount, 8);
  });

  test('the data clock reads the core clock, so one override moves both', () {
    final fixed = DateTime(2026, 12, 6, 9, 30);
    final container = ProviderContainer(
      overrides: [core.clockProvider.overrideWithValue(core.FixedClock(fixed))],
    );
    addTearDown(container.dispose);

    expect(container.read(clockProvider)(), fixed);
  });
}
