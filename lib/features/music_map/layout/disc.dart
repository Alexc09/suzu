import 'dart:math' as math;

/// A round button that can be moved. The words under "and N more" are part of its body: a box
/// that starts at the button's lower edge, centred under it.
class Disc {
  Disc({
    required this.x,
    required this.y,
    required this.radius,
    this.labelWidth = 0,
    this.labelHeight = 0,
  });

  double x;
  double y;
  final double radius;
  final double labelWidth;
  final double labelHeight;

  bool get hasLabel => labelHeight > 0;
}

/// A move; null where one is returned means that none is needed.
typedef Move = ({double x, double y});

/// The shortest move that takes [q] far enough from [p] to leave [gap] between them, or null when
/// there is room already. At most one of the two may have a label.
Move? moveClear(Disc p, Disc q, double gap) {
  final round = _circlesClear(p, q, gap);
  Move? words;
  if (p.hasLabel) {
    words = _labelClear(p, q, gap);
  } else if (q.hasLabel) {
    final back = _labelClear(q, p, gap);
    words = back == null ? null : (x: -back.x, y: -back.y);
  }
  if (round == null) return words;
  if (words == null) return round;
  return _length(words) > _length(round) ? words : round;
}

double _length(Move m) => math.sqrt(m.x * m.x + m.y * m.y);

Move? _circlesClear(Disc p, Disc q, double gap) {
  final dx = q.x - p.x;
  final dy = q.y - p.y;
  final need = p.radius + q.radius + gap;
  final square = dx * dx + dy * dy;
  if (square >= need * need) return null;
  final distance = math.sqrt(square);
  // Exactly on top of each other there is no direction: any fixed one will do.
  if (distance < 0.01) return (x: need * math.sqrt1_2, y: need * math.sqrt1_2);
  final part = (need - distance) / distance;
  return (x: dx * part, y: dy * part);
}

/// Moves [other] clear of the words under [owner].
Move? _labelClear(Disc owner, Disc other, double gap) {
  final half = owner.labelWidth / 2;
  final top = owner.y + owner.radius;
  final bottom = top + owner.labelHeight;
  final dx = other.x - other.x.clamp(owner.x - half, owner.x + half);
  final dy = other.y - other.y.clamp(top, bottom);
  final need = other.radius + gap;
  final square = dx * dx + dy * dy;
  if (square >= need * need) return null;
  final distance = math.sqrt(square);
  if (distance >= 0.01) {
    final part = (need - distance) / distance;
    return (x: dx * part, y: dy * part);
  }
  // The middle of the cover is on the words: out by the nearest side, never up into the button.
  final side = half - (other.x - owner.x).abs() + need;
  final down = bottom - other.y + need;
  if (down <= side) return (x: 0, y: down);
  return (x: other.x < owner.x ? -side : side, y: 0);
}

/// The oval patch of ground the buttons stay on, around (0, 0).
class PatchOval {
  const PatchOval({required this.halfWidth, required this.halfHeight, required this.labelEdge});

  final double halfWidth;
  final double halfHeight;

  /// How far words under a button may go past the oval.
  final double labelEdge;

  /// The move that brings [disc] back inside, or null when it is inside already.
  Move? moveInside(Disc disc) {
    var x = disc.x;
    var y = disc.y;
    for (var round = 0; round < _rounds; round++) {
      final reach = _reach(x, y, halfWidth - disc.radius, halfHeight - disc.radius);
      if (reach > 1) {
        x /= reach;
        y /= reach;
      }
      if (!disc.hasLabel) break;
      final fromX = x;
      final fromY = y;
      final top = disc.radius;
      for (final cornerY in [top, top + disc.labelHeight]) {
        for (final cornerX in [-disc.labelWidth / 2, disc.labelWidth / 2]) {
          final cx = x + cornerX;
          final cy = y + cornerY;
          final out = _reach(cx, cy, halfWidth + labelEdge, halfHeight + labelEdge);
          if (out <= 1) continue;
          x += cx / out - cx;
          y += cy / out - cy;
        }
      }
      if (x == fromX && y == fromY) break;
    }
    final moveX = x - disc.x;
    final moveY = y - disc.y;
    return moveX.abs() + moveY.abs() < _roundingError ? null : (x: moveX, y: moveY);
  }

  /// Rounds of button, words, button …: each may push the other out a little again.
  static const _rounds = 24;
  static const _roundingError = 1e-6;

  /// Above 1 outside an oval with these half sizes.
  static double _reach(double x, double y, double halfWidth, double halfHeight) {
    final u = x / math.max(1, halfWidth);
    final v = y / math.max(1, halfHeight);
    return math.sqrt(u * u + v * v);
  }
}
