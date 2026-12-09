// The song position between the player's state updates (pure).
//
// The player sends its position on every change and every 500 ms while playing
// (docs/architecture.md › Player events). Lyrics and chords need it every frame, so the views move
// it on by the time since the last update, at the playback speed, and smooth out the small
// corrections each update brings.

import 'dart:math' as math;

/// Never move on further than this past the last update: a late update must not let the lyrics
/// run ahead (a little over the 500 ms update period).
const Duration maxPositionLead = Duration(milliseconds: 750);

/// A correction up to this size is closed smoothly; a bigger one (a seek from the notification, a
/// stall) jumps at once.
const Duration maxEasedCorrection = Duration(milliseconds: 500);

/// A small correction is closed at this pace: each frame takes away the share of it that the
/// frame's time is of this.
const Duration correctionEaseTime = Duration(milliseconds: 250);

/// While closing a correction, the view moves at most this much faster or slower than the song
/// (0.5: between half and one and a half times its pace), so it never looks like a jump.
const double maxCorrectionPace = 0.5;

/// The time of the last frame is kept no further than this from when the player read its
/// position; beyond it the two clocks don't match, so the update counts as read at the last frame.
const Duration _maxReadOffset = Duration(seconds: 2);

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

/// When the player read the position, on a ticker's clock: [lastFrame] is the ticker's time of
/// its last frame, [lastFrameStampUs] that frame's raw time stamp and [positionReadAtUs] the read
/// time, both on the monotonic clock. Without both stamps it counts as read at the last frame.
Duration positionReadTime({
  required Duration lastFrame,
  int? lastFrameStampUs,
  int? positionReadAtUs,
}) {
  if (lastFrameStampUs == null || positionReadAtUs == null) return lastFrame;
  final offset = Duration(microseconds: positionReadAtUs - lastFrameStampUs);
  return offset.abs() > _maxReadOffset ? lastFrame : lastFrame + offset;
}

/// The position a view shows frame by frame while following the player. All times come from the
/// caller, on one clock.
///
/// Each update is a little off from where the view had got to (the player's clock runs at its own
/// pace, the update is a moment old). Snapping to it would make the view jump, so a small
/// difference is closed over a few frames, and the shown position never moves backwards while
/// the song plays. Pausing, playing, another song and a big difference jump at once.
class FollowedPosition {
  int _positionMs = 0;
  Duration _positionAt = Duration.zero;
  bool _isPlaying = false;
  int _durationMs = 0;
  int? _songId;

  /// Null: the next frame shows the player's position as it is.
  double? _shownMs;
  Duration _shownAt = Duration.zero;

  bool get isPlaying => _isPlaying;

  /// The player said it was at [positionMs] at time [at].
  void update({
    required int positionMs,
    required bool isPlaying,
    required Duration at,
    int durationMs = 0,
    int? songId,
  }) {
    if (!isPlaying || !_isPlaying || songId != _songId) _shownMs = null;
    _positionMs = positionMs;
    _positionAt = at;
    _isPlaying = isPlaying;
    _durationMs = durationMs;
    _songId = songId;
  }

  /// A seek from the view: show [positionMs] from time [at] at once.
  void jumpTo(int positionMs, Duration at) {
    _positionMs = positionMs;
    _positionAt = at;
    _shownMs = null;
  }

  /// The position to show at [now], at the playback [speed].
  int positionAt(Duration now, {double speed = 1}) {
    final targetMs = estimatedPositionMs(
      positionMs: _positionMs,
      isPlaying: _isPlaying,
      sinceUpdate: now - _positionAt,
      speed: speed,
      durationMs: _durationMs,
    );
    final shownMs = _shownMs;
    if (!_isPlaying || shownMs == null) return _show(targetMs.toDouble(), now);
    final sinceShown = now - _shownAt;

    // Where the view gets to at its own pace, then a share of the way to the player's position.
    final paceMs = shownMs + math.max(0, sinceShown.inMicroseconds) * speed / 1000;
    final correctionMs = targetMs - paceMs;
    if (correctionMs.abs() > maxEasedCorrection.inMilliseconds) {
      return _show(targetMs.toDouble(), now);
    }
    if (sinceShown <= Duration.zero) return shownMs.round();
    final share = math.min(1.0, sinceShown.inMicroseconds / correctionEaseTime.inMicroseconds);
    final maxStepMs = (paceMs - shownMs) * maxCorrectionPace;
    final stepMs = (correctionMs * share).clamp(-maxStepMs, maxStepMs);
    var nextMs = math.max(shownMs, paceMs + stepMs);
    if (_durationMs > 0) nextMs = math.min(nextMs, _durationMs.toDouble());
    return _show(nextMs, now);
  }

  int _show(double positionMs, Duration now) {
    _shownMs = positionMs;
    _shownAt = now;
    return positionMs.round();
  }
}
