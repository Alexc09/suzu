import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/stats/stats_view_model.dart';

import '../../data/test_kit.dart';

void main() {
  test('an open Stats page follows each new play, not only the first', () async {
    final db = inMemoryDatabase();
    addTearDown(db.close);
    final songId = (await seedSongs(db, [scannedSong(1)])).single;
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(FixedClock(DateTime(2026, 12, 5, 15)).asClock),
      ],
    );
    addTearDown(container.dispose);
    container.listen(statsListeningProvider, (_, _) {});
    Future<int> playCount() async =>
        (await container.read(statsListeningProvider.future)).mostPlayed.firstOrNull?.playCount ??
        0;
    Future<void> play() async {
      await container
          .read(playHistoryRepositoryProvider)
          .recordPlay(songId: songId, playedMs: 200000, outcome: PlayOutcome.completed);
      await Future<void>.delayed(const Duration(milliseconds: 30));
    }

    expect(await playCount(), 0);
    for (final expected in [1, 2, 3]) {
      await play();
      expect(await playCount(), expected);
    }
  });
}
