import 'dart:async';

import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/models.dart';

/// A periodic timer the test fires by hand, so the fake player's clock is
/// fully controlled.
class ManualPeriodicTimer implements Timer {
  ManualPeriodicTimer(this._onTick);

  final void Function(Timer timer) _onTick;
  bool _isActive = true;
  int _tick = 0;

  void fire() {
    if (!_isActive) return;
    _tick++;
    _onTick(this);
  }

  @override
  void cancel() => _isActive = false;

  @override
  bool get isActive => _isActive;

  @override
  int get tick => _tick;
}

/// Hands out [ManualPeriodicTimer]s and fires whichever one is running.
class ManualTimers {
  final List<ManualPeriodicTimer> created = [];

  Timer create(Duration period, void Function(Timer timer) onTick) {
    final timer = ManualPeriodicTimer(onTick);
    created.add(timer);
    return timer;
  }

  bool get isRunning => created.any((timer) => timer.isActive);

  /// Fires the running timer [count] times (does nothing while paused).
  void fire([int count = 1]) {
    for (var i = 0; i < count; i++) {
      for (final timer in created.where((t) => t.isActive).toList()) {
        timer.fire();
      }
    }
  }

  /// Ticks needed to play [ms] of audio.
  static int ticksFor(int ms) =>
      (ms / FakePlayerService.tickInterval.inMilliseconds).ceil();
}

QueueItem queueItem(int songId, {int durationMs = 2000}) => QueueItem(
  songId: songId,
  mediaStoreId: 1000 + songId,
  uri: '$mediaStoreAudioUriBase/${1000 + songId}',
  title: 'Song $songId',
  artist: 'Artist',
  album: 'Album',
  durationMs: durationMs,
);

SongRecord songRecord(
  int mediaStoreId,
  String relativeFolder,
  String fileName,
) => SongRecord(
  mediaStoreId: mediaStoreId,
  path: '/storage/emulated/0/$relativeFolder$fileName',
  relativePath: relativeFolder,
  fileName: fileName,
  title: fileName.replaceAll('.mp3', ''),
  artist: '',
  album: '',
  albumArtist: '',
  albumId: 1,
  durationMs: 180000,
  sizeBytes: 3000000,
  mimeType: 'audio/mpeg',
  dateAddedSec: 1700000000,
  dateModifiedSec: 1700000000,
);
