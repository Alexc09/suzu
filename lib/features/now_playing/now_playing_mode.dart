/// What fills the middle of Now playing.
enum NowPlayingMode {
  cover,
  lyrics,
  chords;

  /// What the button of [mode] leads to: there, or back to the cover.
  NowPlayingMode toggled(NowPlayingMode mode) => this == mode ? cover : mode;
}
