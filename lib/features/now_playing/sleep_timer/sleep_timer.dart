import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../platform/models.dart';
import '../../../platform/providers.dart';

/// The sleep timer's choices in minutes (design `openSleep`: 15, 30, 45 minutes and 1 hour).
const List<int> sleepTimerMinuteChoices = [15, 30, 45, 60];

/// How long the music fades out before the timer pauses it ("Music fades out and stops.").
const int sleepTimerFadeMs = 5000;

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
/// After the minutes, the player fades the music out over [sleepTimerFadeMs] and pauses.
/// "End of this song" asks the player to pause when the song ends (it turns itself off after
/// pausing); the player's own pause is exact, so no gap of the next song is heard.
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
    _cancelEndOfSong();
    _stopWatching();
    _timer = Timer(Duration(minutes: minutes), _fadeOutMusic);
    state = SleepTimerAfterMinutes(minutes);
  }

  /// Stops the music when the song playing now ends; replaces any timer already on. Does
  /// nothing when no song is playing.
  void startEndOfSong() {
    final player = ref.read(playerServiceProvider);
    final songId = player.state.currentSongId;
    if (songId == null) return;
    _stopWatching();
    unawaited(player.setPauseAtEndOfSong(true));
    _songWatch = player.states.listen((playerState) {
      if (playerState.currentSongId == songId) return;
      // The player has paused at the end of the song; if it still plays, the song was skipped.
      _stopWatching();
      state = const SleepTimerOff();
      if (playerState.isPlaying) {
        unawaited(player.setPauseAtEndOfSong(false));
        unawaited(player.pause());
      }
    });
    state = SleepTimerEndOfSong(songId);
  }

  void turnOff() {
    _cancelEndOfSong();
    _stopWatching();
    state = const SleepTimerOff();
  }

  void _fadeOutMusic() {
    _stopWatching();
    state = const SleepTimerOff();
    unawaited(ref.read(playerServiceProvider).fadeOutAndPause(sleepTimerFadeMs));
  }

  void _cancelEndOfSong() {
    if (state is SleepTimerEndOfSong) {
      unawaited(ref.read(playerServiceProvider).setPauseAtEndOfSong(false));
    }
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
