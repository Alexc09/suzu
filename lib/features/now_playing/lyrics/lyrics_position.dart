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

/// A difference between the player and the view up to this size is treated as noise in the
/// player's report and closed slowly; a bigger one (a seek from the notification, a stall) jumps at
/// once. The player's report wanders by up to about 250 ms on its own (see [FollowedPosition]).
const Duration maxEasedCorrection = Duration(milliseconds: 300);

/// How slowly the view believes the player's reports: each report moves the view's idea of the
/// song position by the share of the difference that the time since the last report is of this.
const Duration reportTrustTime = Duration(seconds: 6);

/// The view closes the gap to its idea of the song position at this pace: the share of the gap
/// that a frame's time is of this.
const Duration catchUpTime = Duration(seconds: 2);

/// While catching up, the view moves at most this much faster or slower than the song (0.015:
/// 1.5%, under 8 ms on a beat of half a second, so beats and words keep an even pace).
const double maxCatchUpRate = 0.015;

/// For this long after the view jumps (play, a seek, another song), the player's reports are taken
/// as they are and closed quickly: its first report after play can be 300 ms off from the rest.
const Duration settleTime = Duration(milliseconds: 1500);

/// While settling, a difference up to this size is closed quickly; a bigger one jumps.
const Duration maxSettleCorrection = Duration(milliseconds: 500);

/// While settling, the view closes the gap at this pace (the share of it that a frame's time is
/// of this), moving at most this much faster or slower than the song (0.5: between half and one
/// and a half times its pace).
const Duration settleCatchUpTime = Duration(milliseconds: 250);
const double maxSettleRate = 0.5;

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
/// The view runs as a steady clock at the playback speed. The player's reports are noisy: its
/// position comes through a MediaController, which only hears the real position every 3 s and
/// guesses in between, so it jumps about 30-75 ms ahead every 3 s and falls back about 200-240 ms
/// every 15 s or so. Following each report would make beats and words go fast, slow, fast. So
/// each report only nudges the view's idea of the song position a little ([reportTrustTime]),
/// and the view moves towards that idea at most [maxCatchUpRate] faster or slower than the song,
/// never backwards. Pausing, playing, another song, a seek, a speed change and a big difference
/// ([maxEasedCorrection]) jump at once; the reports in the [settleTime] after a jump are closed
/// quickly instead.
class FollowedPosition {
  int _positionMs = 0;
  Duration _positionAt = Duration.zero;
  bool _isPlaying = false;
  int _durationMs = 0;
  int? _songId;

  /// A report that the next frame still has to take in.
  bool _hasNewReport = false;

  /// True: the next frame shows the player's position as it is.
  bool _restart = true;

  /// The view's idea of the song position: [_ideaMs] at [_ideaAt], moving on at the speed.
  double _ideaMs = 0;
  Duration _ideaAt = Duration.zero;

  /// What the view showed last: [_shownMs] at [_shownAt], at [_speed].
  double _shownMs = 0;
  Duration _shownAt = Duration.zero;
  double _speed = 1;

  /// Reports read up to this time are closed quickly ([settleTime]).
  Duration _settleUntil = Duration.zero;

  bool get isPlaying => _isPlaying;

  /// The player said it was at [positionMs] at time [at].
  void update({
    required int positionMs,
    required bool isPlaying,
    required Duration at,
    int durationMs = 0,
    int? songId,
  }) {
    if (!isPlaying || !_isPlaying || songId != _songId) _restart = true;
    _positionMs = positionMs;
    _positionAt = at;
    _isPlaying = isPlaying;
    _durationMs = durationMs;
    _songId = songId;
    _hasNewReport = true;
  }

  /// A seek from the view: show [positionMs] from time [at] at once.
  void jumpTo(int positionMs, Duration at) {
    _positionMs = positionMs;
    _positionAt = at;
    _restart = true;
  }

  /// The position to show at [now], at the playback [speed].
  int positionAt(Duration now, {double speed = 1}) {
    if (!_isPlaying || _restart || speed != _speed) return _startAt(now, speed);
    if (_hasNewReport && !_takeReport(speed)) return _startAt(now, speed);

    // Moving on is held [maxPositionLead] after the last report, as in [estimatedPositionMs].
    final heldAt = _positionAt + maxPositionLead;
    final until = now < heldAt ? now : heldAt;
    final sinceShownMs = math.max(0, (until - _shownAt).inMicroseconds) / 1000;
    final paceMs = _shownMs + sinceShownMs * speed;
    final gapMs = _ideaMs + _msBetween(_ideaAt, until) * speed - paceMs;
    final isSettling = _ideaAt <= _settleUntil;
    final maxStepMs = sinceShownMs * speed * (isSettling ? maxSettleRate : maxCatchUpRate);
    final closeTime = isSettling ? settleCatchUpTime : catchUpTime;
    final stepMs = (gapMs * sinceShownMs / closeTime.inMilliseconds).clamp(-maxStepMs, maxStepMs);
    var nextMs = paceMs + stepMs;
    if (_durationMs > 0) nextMs = math.min(nextMs, _durationMs.toDouble());
    _shownMs = math.max(_shownMs, nextMs);
    if (until > _shownAt) _shownAt = until;
    return _shownMs.round();
  }

  /// Takes in the last report; false when it is too far from the view to be noise.
  bool _takeReport(double speed) {
    _hasNewReport = false;
    final isSettling = _positionAt <= _settleUntil;
    final shownThenMs = _shownMs + _msBetween(_shownAt, _positionAt) * speed;
    final maxCorrection = isSettling ? maxSettleCorrection : maxEasedCorrection;
    if ((_positionMs - shownThenMs).abs() > maxCorrection.inMilliseconds) return false;
    final ideaThenMs = _ideaMs + _msBetween(_ideaAt, _positionAt) * speed;
    final sinceLastMs = math.max(0, _msBetween(_ideaAt, _positionAt));
    final share = isSettling ? 1 : 1 - math.exp(-sinceLastMs / reportTrustTime.inMilliseconds);
    _ideaMs = ideaThenMs + (_positionMs - ideaThenMs) * share;
    _ideaAt = _positionAt;
    return true;
  }

  /// Shows the player's position as it is, and starts the view's idea of it there.
  int _startAt(Duration now, double speed) {
    _restart = false;
    _hasNewReport = false;
    _speed = speed;
    _ideaMs = _positionMs.toDouble();
    _ideaAt = _positionAt;
    final positionMs = estimatedPositionMs(
      positionMs: _positionMs,
      isPlaying: _isPlaying,
      sinceUpdate: now - _positionAt,
      speed: speed,
      durationMs: _durationMs,
    );
    _shownMs = positionMs.toDouble();
    _shownAt = now;
    _settleUntil = now + settleTime;
    return positionMs;
  }

  static double _msBetween(Duration from, Duration to) => (to - from).inMicroseconds / 1000;
}
