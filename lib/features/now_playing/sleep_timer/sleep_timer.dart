import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';
import '../../../platform/models.dart';
import '../../../platform/providers.dart';

/// The sleep timer's choices in minutes (design `openSleep`: 15, 30, 45 minutes and 1 hour).
const List<int> sleepTimerMinuteChoices = [15, 30, 45, 60];

/// Shows and sets the sleep timer (design "Sleep timer": "Music fades out and stops."). The timer
/// itself runs in the playback service, so it also stops the music after the app was closed; the
/// app opened again finds it here.
class SleepTimerController extends Notifier<SleepTimerState> {
  @override
  SleepTimerState build() {
    final player = ref.watch(playerServiceProvider);
    final changes = player.sleepTimers.listen((timer) => state = timer);
    // The service can't tell of a timer that ran out while the phone slept.
    final lifecycle = AppLifecycleListener(onResume: _ask);
    ref.onDispose(() {
      unawaited(changes.cancel());
      lifecycle.dispose();
    });
    _ask();
    return player.sleepTimer;
  }

  /// Stops the music after [minutes] minutes; replaces any timer already on.
  void startMinutes(int minutes) =>
      unawaited(ref.read(playerServiceProvider).startSleepTimer(minutes));

  /// Stops the music when the song playing now ends; replaces any timer already on. Does
  /// nothing when no song is playing.
  void startEndOfSong() => unawaited(ref.read(playerServiceProvider).startSleepTimerAtEndOfSong());

  void turnOff() => unawaited(ref.read(playerServiceProvider).turnOffSleepTimer());

  /// The answer comes as a change.
  void _ask() => unawaited(ref.read(playerServiceProvider).getSleepTimer());
}

final sleepTimerProvider = NotifierProvider<SleepTimerController, SleepTimerState>(
  SleepTimerController.new,
);

/// The minutes left of a timer that counts minutes, kept up to date while shown; null for others.
final sleepTimerMinutesLeftProvider = Provider.autoDispose<int?>((ref) {
  final timer = ref.watch(sleepTimerProvider);
  if (timer is! SleepTimerAfterMinutes) return null;
  final now = ref.watch(clockProvider).now();
  final minutesLeft = timer.minutesLeft(now);
  if (minutesLeft > 1) {
    final nextChange = timer.endsAt.subtract(Duration(minutes: minutesLeft - 1));
    final update = Timer(nextChange.difference(now), ref.invalidateSelf);
    ref.onDispose(update.cancel);
  }
  return minutesLeft;
});
