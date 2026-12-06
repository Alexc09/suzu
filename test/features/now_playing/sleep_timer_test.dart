import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/now_playing/sleep_timer/sleep_timer.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../platform/platform_test_kit.dart';

/// The sleep timer asks the player for a fade-out and for "pause when this song ends" (the
/// player does both natively), instead of pausing from Dart.
void main() {
  late ManualTimers timers;
  late FakePlayerService player;
  late ProviderContainer container;

  setUp(() async {
    timers = ManualTimers();
    player = FakePlayerService(periodicTimer: timers.create);
    container = ProviderContainer(overrides: [playerServiceProvider.overrideWithValue(player)]);
    await player.setQueue([queueItem(1), queueItem(2)]);
  });

  tearDown(() {
    container.dispose();
    player.dispose();
  });

  testWidgets('after the minutes the music fades out over 5 seconds and pauses', (tester) async {
    container.read(sleepTimerProvider.notifier).startMinutes(15);
    await tester.pump(const Duration(minutes: 14));
    expect(player.fadeOutRequests, isEmpty);
    await tester.pump(const Duration(minutes: 1, seconds: 1));
    expect(player.fadeOutRequests, [sleepTimerFadeMs]);
    expect(sleepTimerFadeMs, 5000);
    expect(container.read(sleepTimerProvider), const SleepTimerOff());
  });

  test('"End of this song" turns the player\'s own pause-at-end on, and cancel turns it off', () {
    final timer = container.read(sleepTimerProvider.notifier);
    timer.startEndOfSong();
    expect(player.isPauseAtEndOfSongOn, isTrue);
    expect(container.read(sleepTimerProvider), const SleepTimerEndOfSong(1));
    timer.turnOff();
    expect(player.isPauseAtEndOfSongOn, isFalse);
  });

  test('replacing "End of this song" by minutes cancels the pause-at-end', () {
    final timer = container.read(sleepTimerProvider.notifier);
    timer.startEndOfSong();
    timer.startMinutes(30);
    expect(player.isPauseAtEndOfSongOn, isFalse);
    timer.turnOff();
  });

  test('the song ends: the player paused itself, the timer is off and sends no pause', () async {
    final timer = container.read(sleepTimerProvider.notifier);
    timer.startEndOfSong();
    final commandsBefore = player.commandCount;
    timers.fire(MockTicks.forSong);
    await Future<void>.delayed(Duration.zero);
    expect(player.state.currentSongId, 2);
    expect(player.state.isPlaying, isFalse);
    expect(player.isPauseAtEndOfSongOn, isFalse);
    expect(container.read(sleepTimerProvider), const SleepTimerOff());
    expect(player.commandCount, commandsBefore);
  });
}

/// Ticks to play one 2-second made-up song to its end.
abstract final class MockTicks {
  static final int forSong = ManualTimers.ticksFor(2000);
}
