import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../data/repositories/play_history_repository.dart';
import '../../platform/player_service.dart';
import '../../platform/providers.dart';

/// Moves finished songs from the playback service's inbox into the database.
///
/// The Kotlin playback service records every play itself (it runs as long as music plays,
/// also with the app's screen closed or swiped away), so nothing here has to be awake while a
/// song plays. This only saves what waits: at app start, when the app comes back to the
/// front, and after each song while the app runs. A play is confirmed (deleted on the Kotlin
/// side) only after it is saved; a play saved twice is ignored by its key.
class PlayRecorder {
  PlayRecorder(this._player, this._history);

  /// Plays taken per bridge call; more wait for the next round of the same save.
  static const int playsPerTake = 200;

  final PlayerService _player;
  final PlayHistoryRepository _history;
  Future<void>? _running;
  bool _isAskedAgain = false;

  /// Saves every waiting play. Calls during a save run it once more after, so a play that
  /// arrives meanwhile is not left waiting.
  Future<void> saveWaitingPlays() {
    final running = _running;
    if (running != null) {
      _isAskedAgain = true;
      return running;
    }
    return _running = _saveUntilQuiet().whenComplete(() => _running = null);
  }

  Future<void> _saveUntilQuiet() async {
    do {
      _isAskedAgain = false;
      await _saveAll();
    } while (_isAskedAgain);
  }

  Future<void> _saveAll() async {
    while (true) {
      final plays = await _player.takeFinishedPlays(playsPerTake);
      if (plays.isEmpty) return;
      await _history.savePlays(plays);
      await _player.confirmFinishedPlays([
        for (final play in plays) play.playKey,
      ]);
      if (plays.length < playsPerTake) return;
    }
  }
}

final playRecorderProvider = Provider<PlayRecorder>(
  (ref) => PlayRecorder(
    ref.watch(playerServiceProvider),
    ref.watch(playHistoryRepositoryProvider),
  ),
);

/// Saves waiting plays now, after each song, and whenever the app comes back to the front.
/// Read once by the main shell.
final playRecorderRunnerProvider = Provider<void>((ref) {
  final recorder = ref.watch(playRecorderProvider);
  void save() => unawaited(
    recorder.saveWaitingPlays().catchError((Object error, StackTrace stack) {
      // The plays stay in the inbox; the next song or app start saves them.
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'play recorder',
          context: ErrorDescription('while saving finished songs'),
        ),
      );
    }),
  );
  save();
  final songs = ref
      .watch(playerServiceProvider)
      .playEvents
      .listen((_) => save());
  final lifecycle = AppLifecycleListener(onResume: save);
  ref.onDispose(() {
    songs.cancel();
    lifecycle.dispose();
  });
});
