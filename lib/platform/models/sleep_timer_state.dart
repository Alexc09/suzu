import 'package:flutter/foundation.dart';

/// Whether the sleep timer is on, and how it ends. The playback service runs it.
@immutable
sealed class SleepTimerState {
  const SleepTimerState();

  bool get isOn => this is! SleepTimerOff;
}

class SleepTimerOff extends SleepTimerState {
  const SleepTimerOff();
}

/// Music stops at [endsAt], after the [minutes] that were picked.
class SleepTimerAfterMinutes extends SleepTimerState {
  const SleepTimerAfterMinutes(this.minutes, {required this.endsAt});

  final int minutes;
  final DateTime endsAt;

  /// The minutes left at [now], begun ones counted: from [minutes] down to 1.
  int minutesLeft(DateTime now) =>
      (endsAt.difference(now).inMilliseconds / Duration.millisecondsPerMinute).ceil().clamp(
        1,
        minutes,
      );

  @override
  bool operator ==(Object other) =>
      other is SleepTimerAfterMinutes && other.minutes == minutes && other.endsAt == endsAt;

  @override
  int get hashCode => Object.hash(minutes, endsAt);
}

/// Music stops when the song playing now ends.
class SleepTimerEndOfSong extends SleepTimerState {
  const SleepTimerEndOfSong();
}
