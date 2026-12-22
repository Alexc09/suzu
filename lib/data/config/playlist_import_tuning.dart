part of 'tuning.dart';

/// Playlists › Import playlist: how a line of an M3U file finds its song.
class PlaylistImportTuning {
  const PlaylistImportTuning({this.durationToleranceSeconds = 2, this.maxFileMegabytes = 16});

  factory PlaylistImportTuning._read(_Reader r) {
    const d = PlaylistImportTuning();
    return PlaylistImportTuning(
      durationToleranceSeconds: r.number(
        'durationToleranceSeconds',
        d.durationToleranceSeconds,
        min: 0,
        max: 60,
      ),
      maxFileMegabytes: r.integer('maxFileMegabytes', d.maxFileMegabytes, min: 1, max: 256),
    );
  }

  /// When only the file name is known and several songs share it, the song whose length is
  /// within this many seconds of the file's `#EXTINF` length is taken (if exactly one is).
  final double durationToleranceSeconds;

  /// A bigger file is no playlist (100,000 songs take about 15 MB): it is not read, so it can't fill
  /// the phone's memory.
  final int maxFileMegabytes;

  int get maxFileBytes => maxFileMegabytes * 1024 * 1024;
}
