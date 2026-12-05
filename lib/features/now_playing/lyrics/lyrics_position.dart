// The song position between the player's state updates (pure).
//
// The player sends its position on every change and every 500 ms while playing
// (docs/architecture.md › Player events). Lyrics need it every frame, so the view moves it on
// by the time since the last update, at the playback speed.

/// Never move on further than this past the last update: a late update must not let the lyrics
/// run ahead (a little over the 500 ms update period).
const Duration maxPositionLead = Duration(milliseconds: 750);

/// The position [sinceUpdate] after an update that said [positionMs], at [speed]. While paused
/// it stays at [positionMs]; it never passes [durationMs] when that is known (above 0).
int estimatedPositionMs({
  required int positionMs,
  required bool isPlaying,
  required Duration sinceUpdate,
  double speed = 1,
  int durationMs = 0,
}) {
  if (!isPlaying || sinceUpdate <= Duration.zero) return positionMs;
  final lead = sinceUpdate > maxPositionLead ? maxPositionLead : sinceUpdate;
  final estimateMs = positionMs + (lead.inMicroseconds * speed / 1000).round();
  return durationMs > 0 && estimateMs > durationMs ? durationMs : estimateMs;
}
