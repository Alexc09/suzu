part of 'tuning.dart';

/// Android Auto: the browse tree snapshot the app sends to the playback service
/// (lib/app/car/car_library_sync.dart).
class CarTuning {
  const CarTuning({this.snapshotDelayMs = 2000, this.recentSongCount = 50});

  factory CarTuning._read(_Reader r) {
    const d = CarTuning();
    return CarTuning(
      snapshotDelayMs: r.integer('snapshotDelayMs', d.snapshotDelayMs, min: 0, max: 60000),
      recentSongCount: r.integer('recentSongCount', d.recentSongCount, min: 1, max: 500),
    );
  }

  /// After a change (a scan, a new favourite, a finished song) the app waits this long for more
  /// changes, then sends one new snapshot.
  final int snapshotDelayMs;

  /// The car's Recently played shows this many songs, newest first.
  final int recentSongCount;
}
