import 'dart:math' as math;
import 'dart:ui' show Offset;

import '../layout/disc.dart';
import 'bubble_tuning.dart';

const _stepsPerSecond = 60;
const _pushRounds = 4;
const _straightPushRounds = 40;

/// Bubbles are pushed this much further than the gap, so that rounding never leaves them closer.
const _overPush = 0.02;

/// Slower than this is standing still.
const _slowest = 0.04;

/// How much of the finger's newest speed counts; the rest is the speed before.
const _newestSpeed = 0.4;

/// The round song buttons of an open neighbourhood as bubbles: one is dragged, the others make
/// room. Pure movement: the page passes on the finger and the time and draws [positionOf].
///
/// Everything is measured from the middle of the oval. Time goes in steps of 1/60 s whatever the
/// screen's speed, so the same finger gives the same path at 60 and 120 Hz.
class BubbleField {
  /// [discs] are moved by the field. With [reduceMotion] nothing slides: bubbles are pushed
  /// straight to where they are clear.
  BubbleField({
    required List<Disc> discs,
    required this.oval,
    this.tuning = const BubbleTuning(),
    this.reduceMotion = false,
  }) : _bubbles = [for (final disc in discs) _Bubble(disc)];

  final PatchOval oval;
  final BubbleTuning tuning;
  final bool reduceMotion;
  final List<_Bubble> _bubbles;

  _Hold? _hold;

  /// Time not yet used by a step, in microseconds × steps per second (whole numbers only).
  int _waiting = 0;
  int _stepsSinceTouch = 0;
  bool _resting = true;

  /// True while [advance] must be called on every frame.
  bool get isActive => _hold != null || !_resting;

  /// The bubble that follows the finger, or null (also while the finger may still be tapping).
  int? get dragged => (_hold?.moved ?? false) ? _hold!.index : null;

  /// Where to draw bubble [index]: between its last two steps, so a 120 Hz screen has something
  /// new in every frame.
  Offset positionOf(int index) {
    final b = _bubbles[index];
    if (_resting || reduceMotion || _hold?.index == index) return Offset(b.disc.x, b.disc.y);
    final part = _waiting / Duration.microsecondsPerSecond;
    return Offset(b.fromX + (b.disc.x - b.fromX) * part, b.fromY + (b.disc.y - b.fromY) * part);
  }

  /// A finger goes down on bubble [index] and stops it. A second finger is ignored.
  void grab(int index, Offset finger) {
    if (_hold != null) return;
    if (!isActive) _waiting = 0;
    final bubble = _bubbles[index]..stop();
    _hold = _Hold(index, finger, bubble.disc);
  }

  void dragTo(Offset finger) {
    final hold = _hold;
    if (hold == null) return;
    if (!hold.moved && (finger - hold.down).distance < tuning.dragStart) return;
    if (hold.moved && finger == hold.finger) return;
    hold
      ..moved = true
      ..finger = finger
      ..stillFor = Duration.zero;
    final disc = _bubbles[hold.index].disc
      ..x = finger.dx - hold.offset.dx
      ..y = finger.dy - hold.offset.dy;
    final back = oval.moveInside(disc);
    if (back != null) {
      disc
        ..x += back.x
        ..y += back.y;
    }
    _wake();
  }

  /// The finger goes up, or the touch is [cancelled] (then there is no flick). True when it was a
  /// drag, false for a tap.
  bool release({bool cancelled = false}) {
    final hold = _hold;
    if (hold == null) return false;
    _hold = null;
    if (!hold.moved) return false;
    final bubble = _bubbles[hold.index];
    // The last move may not have had its step yet.
    if (hold.isAhead(bubble.disc)) hold.measureSpeed(bubble);
    final noFlick = cancelled || reduceMotion || hold.stillFor >= tuning.heldStill;
    noFlick ? bubble.stop() : bubble.limitSpeed(tuning.fastestFlick);
    _wake();
    return true;
  }

  void _wake() {
    _stepsSinceTouch = 0;
    if (!_resting) return;
    _resting = false;
    for (final b in _bubbles) {
      b.markFrom();
    }
  }

  /// Lets [elapsed] pass: the time since the frame before.
  void advance(Duration elapsed) {
    if (!isActive) return;
    _hold?.stillFor += elapsed;
    _waiting += elapsed.inMicroseconds * _stepsPerSecond;
    for (var i = 0; _waiting >= Duration.microsecondsPerSecond; i++) {
      if (i == tuning.mostStepsPerFrame) {
        _waiting %= Duration.microsecondsPerSecond;
        break;
      }
      _waiting -= Duration.microsecondsPerSecond;
      if (!_resting) _step();
    }
  }

  void _step() {
    _stepsSinceTouch++;
    final slides = !reduceMotion && _stepsSinceTouch <= tuning.calmAfterSteps;
    final held = _hold == null ? null : _bubbles[_hold!.index];
    var busy = false;
    for (final b in _bubbles) {
      b.markFrom();
      if (b == held) continue;
      if (slides) {
        busy = b.slide(tuning.friction) || busy;
      } else {
        b.stop();
      }
    }
    if (held != null) _hold!.step(held);
    for (var round = 0; round < (slides ? _pushRounds : _straightPushRounds); round++) {
      if (!_pushAll(held, slides ? tuning.pushToSpeed : 0)) break;
      busy = true;
    }
    if (!busy || _stepsSinceTouch >= tuning.restAfterSteps) _rest();
  }

  void _rest() {
    _resting = true;
    for (final b in _bubbles) {
      if (b != (_hold == null ? null : _bubbles[_hold!.index])) b.stop();
    }
  }

  /// One round of pushing; false when every bubble had room.
  bool _pushAll(_Bubble? held, double toSpeed) {
    var pushed = false;
    for (var i = 0; i < _bubbles.length; i++) {
      final p = _bubbles[i];
      for (var k = i + 1; k < _bubbles.length; k++) {
        final q = _bubbles[k];
        if (moveClear(p.disc, q.disc, tuning.gap) == null) continue;
        final move = moveClear(p.disc, q.disc, tuning.gap + _overPush)!;
        // The bubble under the finger stays there: the other one makes all the room.
        final share = p == held ? 1.0 : (q == held ? 0.0 : 0.5);
        p.push(move, share - 1, toSpeed);
        q.push(move, share, toSpeed);
        pushed = true;
      }
    }
    for (final b in _bubbles) {
      final back = oval.moveInside(b.disc);
      if (back == null) continue;
      b.bounceOff(back, tuning.bounce);
      if (b != held) pushed = true;
    }
    return pushed;
  }
}

/// A finger on a bubble.
class _Hold {
  _Hold(this.index, this.down, Disc disc)
    : finger = down,
      offset = down - Offset(disc.x, disc.y),
      _lastX = disc.x,
      _lastY = disc.y;

  final int index;
  final Offset down;

  /// From the bubble's middle to the finger.
  final Offset offset;
  Offset finger;
  bool moved = false;
  Duration stillFor = Duration.zero;

  /// Where the bubble was when its speed was measured last, and the steps since.
  double _lastX;
  double _lastY;
  int _steps = 0;

  bool isAhead(Disc disc) => disc.x != _lastX || disc.y != _lastY;

  void step(_Bubble bubble) {
    _steps++;
    if (isAhead(bubble.disc)) measureSpeed(bubble);
  }

  /// The finger's speed, smoothed, for the flick.
  void measureSpeed(_Bubble bubble) {
    final steps = math.max(1, _steps);
    double smooth(double before, double way) =>
        before * (1 - _newestSpeed) + way / steps * _newestSpeed;
    bubble
      ..speedX = smooth(bubble.speedX, bubble.disc.x - _lastX)
      ..speedY = smooth(bubble.speedY, bubble.disc.y - _lastY);
    _lastX = bubble.disc.x;
    _lastY = bubble.disc.y;
    _steps = 0;
  }
}

class _Bubble {
  _Bubble(this.disc) : fromX = disc.x, fromY = disc.y;

  final Disc disc;
  double speedX = 0;
  double speedY = 0;

  /// Where it was one step ago.
  double fromX;
  double fromY;

  void markFrom() {
    fromX = disc.x;
    fromY = disc.y;
  }

  void stop() => speedX = speedY = 0;

  /// One step at its speed; false when it stands still.
  bool slide(double friction) {
    disc
      ..x += speedX
      ..y += speedY;
    speedX *= friction;
    speedY *= friction;
    if (speedX.abs() + speedY.abs() >= _slowest) return true;
    stop();
    return false;
  }

  void push(Move move, double share, double toSpeed) {
    disc
      ..x += move.x * share
      ..y += move.y * share;
    speedX += move.x * share * toSpeed;
    speedY += move.y * share * toSpeed;
  }

  /// Back inside by [back]; the speed towards the edge turns round, weaker.
  void bounceOff(Move back, double bounce) {
    disc
      ..x += back.x
      ..y += back.y;
    final length = math.sqrt(back.x * back.x + back.y * back.y);
    final inX = back.x / length;
    final inY = back.y / length;
    final inward = speedX * inX + speedY * inY;
    if (inward >= 0) return;
    speedX -= (1 + bounce) * inward * inX;
    speedY -= (1 + bounce) * inward * inY;
  }

  void limitSpeed(double fastest) {
    final speed = math.sqrt(speedX * speedX + speedY * speedY);
    if (speed <= fastest) return;
    speedX *= fastest / speed;
    speedY *= fastest / speed;
  }
}
