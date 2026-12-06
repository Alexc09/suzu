import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../platform/models.dart';
import '../../../platform/providers.dart';

/// The sleep timer's choices in minutes (design `openSleep`: 15, 30, 45 minutes and 1 hour).
const List<int> sleepTimerMinuteChoices = [15, 30, 45, 60];

/// Whether the sleep timer is on, and how it ends.
@immutable
sealed class SleepTimerState {
  const SleepTimerState();

  bool get isOn => this is! SleepTimerOff;
}

class SleepTimerOff extends SleepTimerState {
  const SleepTimerOff();
}

/// Music stops after [minutes] minutes.
class SleepTimerAfterMinutes extends SleepTimerState {
  const SleepTimerAfterMinutes(this.minutes);

  final int minutes;

  @override
  bool operator ==(Object other) => other is SleepTimerAfterMinutes && other.minutes == minutes;

  @override
  int get hashCode => minutes.hashCode;
}

/// Music stops when the song [songId] ends.
class SleepTimerEndOfSong extends SleepTimerState {
  const SleepTimerEndOfSong(this.songId);

  final int songId;

  @override
  bool operator ==(Object other) => other is SleepTimerEndOfSong && other.songId == songId;

  @override
  int get hashCode => songId.hashCode;
}

/// The sleep timer (design "Sleep timer": "Music fades out and stops."). It lives as long as the
/// app, so it keeps running when Now playing closes.
///
/// The player has no volume control on the Dart side yet, so the music pauses at the end
/// without a fade. "End of this song" pauses as soon as the player moves on to another song.
class SleepTimerController extends Notifier<SleepTimerState> {
  Timer? _timer;
  StreamSubscription<PlayerState>? _songWatch;

  @override
  SleepTimerState build() {
    ref.onDispose(_stopWatching);
    return const SleepTimerOff();
  }

  /// Stops the music after [minutes] minutes; replaces any timer already on.
  void startMinutes(int minutes) {
    _stopWatching();
    _timer = Timer(Duration(minutes: minutes), _stopMusic);
    state = SleepTimerAfterMinutes(minutes);
  }

  /// Stops the music when the song playing now ends; replaces any timer already on. Does
  /// nothing when no song is playing.
  void startEndOfSong() {
    final player = ref.read(playerServiceProvider);
    final songId = player.state.currentSongId;
    if (songId == null) return;
    _stopWatching();
    _songWatch = player.states.listen((playerState) {
      if (playerState.currentSongId != songId) _stopMusic();
    });
    state = SleepTimerEndOfSong(songId);
  }

  void turnOff() {
    _stopWatching();
    state = const SleepTimerOff();
  }

  void _stopMusic() {
    _stopWatching();
    state = const SleepTimerOff();
    unawaited(ref.read(playerServiceProvider).pause());
  }

  void _stopWatching() {
    _timer?.cancel();
    _timer = null;
    unawaited(_songWatch?.cancel());
    _songWatch = null;
  }
}

final sleepTimerProvider = NotifierProvider<SleepTimerController, SleepTimerState>(
  SleepTimerController.new,
);
