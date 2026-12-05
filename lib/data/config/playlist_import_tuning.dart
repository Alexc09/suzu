part of 'tuning.dart';

/// Playlists › Import playlist: how a line of an M3U file finds its song.
class PlaylistImportTuning {
  const PlaylistImportTuning({this.durationToleranceSeconds = 2});

  factory PlaylistImportTuning._read(_Reader r) {
    const d = PlaylistImportTuning();
    return PlaylistImportTuning(
      durationToleranceSeconds: r.number(
        'durationToleranceSeconds',
        d.durationToleranceSeconds,
        min: 0,
        max: 60,
      ),
    );
  }

  /// When only the file name is known and several songs share it, the song whose length is
  /// within this many seconds of the file's `#EXTINF` length is taken (if exactly one is).
  final double durationToleranceSeconds;
}
