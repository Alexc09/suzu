import 'dart:math' as math;
import 'dart:ui' show Offset;

import '../layout/stable_random.dart';

const _quickestSeconds = 5.5;
const _moreSeconds = 4.0;
const _widest = 3.0;
const _leastHeight = 1.75;
const _moreHeight = 1.75;

/// How one cover floats: a small slow round of its own. It never goes further than about 3.6 dp
/// from its place, so two covers with 8 dp between them can't touch.
class CoverFloat {
  /// [random] gives the next cover its own rhythm.
  CoverFloat(SeededRandom random)
    : _seconds = _quickestSeconds + random.next() * _moreSeconds,
      _start = random.next(),
      _width = random.nextCentred() * 2 * _widest,
      _height = _leastHeight + random.next() * _moreHeight;

  final double _seconds;
  final double _start;
  final double _width;
  final double _height;

  Offset at(double seconds) {
    final angle = (_start + seconds / _seconds) * 2 * math.pi;
    return Offset(math.sin(angle) * _width, math.cos(angle) * _height);
  }
}
