import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/clock.dart';
import 'package:music_player/features/now_playing/sleep_timer/sleep_timer.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';

import '../../platform/platform_test_kit.dart';

/// The sleep timer runs in the playback service; the app starts it, shows it and turns it off.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final clock = FixedClock(DateTime(2026, 3, 1, 23));
  late ManualTimers timers;
  late _CountingPlayer player;
  late ProviderContainer container;

  /// The app's Dart side; a second one is the app opened again.
  ProviderContainer openApp() => ProviderContainer(
    overrides: [
      playerServiceProvider.overrideWith((ref) => player),
      clockProvider.overrideWithValue(clock),
    ],
  );

  setUp(() async {
    timers = ManualTimers();
    player = _CountingPlayer(periodicTimer: timers.create, now: clock.now);
    container = openApp();
    await player.setQueue([queueItem(1), queueItem(2)]);
  });

  tearDown(() {
    container.dispose();
    player.dispose();
  });

  testWidgets('after the minutes the music stops', (tester) async {
    container.read(sleepTimerProvider.notifier).startMinutes(15);
    expect(container.read(sleepTimerProvider).isOn, isTrue);
    await tester.pump(const Duration(minutes: 14));
    expect(player.state.isPlaying, isTrue);
    await tester.pump(const Duration(minutes: 1, seconds: 1));
    expect(player.state.isPlaying, isFalse);
    expect(container.read(sleepTimerProvider), const SleepTimerOff());
  });

  testWidgets('the app is swiped away: the timer runs on, and shows in the app opened again', (
    tester,
  ) async {
    container.read(sleepTimerProvider.notifier).startMinutes(30);
    container.dispose();
    await tester.pump(const Duration(minutes: 8));
    clock.time = clock.time.add(const Duration(minutes: 8));

    container = openApp();
    final timer = container.read(sleepTimerProvider);
    expect(timer, isA<SleepTimerAfterMinutes>().having((t) => t.minutes, 'minutes', 30));
    final left = container.listen(sleepTimerMinutesLeftProvider, (_, _) {});
    expect(left.read(), 22);
    clock.time = clock.time.add(const Duration(minutes: 1));
    await tester.pump(const Duration(minutes: 1));
    expect(left.read(), 21);
    left.close();

    await tester.pump(const Duration(minutes: 21));
    expect(player.state.isPlaying, isFalse);
    expect(container.read(sleepTimerProvider), const SleepTimerOff());
  });

  testWidgets('the app opened again can turn the timer off', (tester) async {
    container.read(sleepTimerProvider.notifier).startMinutes(30);
    container.dispose();
    container = openApp();
    container.read(sleepTimerProvider.notifier).turnOff();
    expect(container.read(sleepTimerProvider), const SleepTimerOff());
    await tester.pump(const Duration(minutes: 31));
    expect(player.state.isPlaying, isTrue);
  });

  testWidgets('a new timer replaces the old one', (tester) async {
    final timer = container.read(sleepTimerProvider.notifier);
    timer.startEndOfSong();
    timer.startMinutes(15);
    timer.startMinutes(30);
    timers.fire(MockTicks.forSong);
    expect(player.state.currentSongId, 2);
    expect(player.state.isPlaying, isTrue, reason: 'no pause at the end of the song');
    await tester.pump(const Duration(minutes: 29));
    expect(player.state.isPlaying, isTrue);
    timer.turnOff();
  });

  test('"End of this song": the timer is off after the song, and Play goes on', () async {
    container.read(sleepTimerProvider.notifier).startEndOfSong();
    expect(container.read(sleepTimerProvider), isA<SleepTimerEndOfSong>());
    timers.fire(MockTicks.forSong);
    expect(player.state.currentSongId, 1, reason: 'the player pauses on the song that ended');
    expect(player.state.isPlaying, isFalse);
    expect(container.read(sleepTimerProvider), const SleepTimerOff());

    await player.play();
    await pumpEventQueue();
    expect(player.state.currentSongId, 2);
    expect(player.state.isPlaying, isTrue, reason: 'the user pressed Play');
  });

  test('the app on screen again asks the service for the timer', () async {
    container.read(sleepTimerProvider);
    final asked = player.sleepTimerAsks;
    final binding = TestWidgetsFlutterBinding.instance;
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      binding.handleAppLifecycleStateChanged(state);
    }
    expect(player.sleepTimerAsks, asked + 1);
  });
}

class _CountingPlayer extends FakePlayerService {
  _CountingPlayer({super.periodicTimer, super.now});

  int sleepTimerAsks = 0;

  @override
  Future<SleepTimerState> getSleepTimer() {
    sleepTimerAsks++;
    return super.getSleepTimer();
  }
}

/// Ticks to play one 2-second made-up song to its end.
abstract final class MockTicks {
  static final int forSong = ManualTimers.ticksFor(2000);
}
