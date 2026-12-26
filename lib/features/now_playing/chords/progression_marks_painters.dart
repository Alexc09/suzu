import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import '../../../data/chords/progression_marks.dart';

/// The whole song as a line (`.pj-rail`).
class ProgressionRailPainter extends CustomPainter {
  const ProgressionRailPainter({required this.color});

  final Color color;

  static const double _height = 4;
  static const double _opacity = 0.7;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.height / 2;
    canvas.drawRRect(
      RRect.fromLTRBR(
        0,
        middle - _height / 2,
        size.width,
        middle + _height / 2,
        const Radius.circular(_height / 2),
      ),
      Paint()..color = color.withValues(alpha: _opacity),
    );
  }

  @override
  bool shouldRepaint(ProgressionRailPainter old) => old.color != color;
}

/// The places of a progression on that line (`.pj-mark`).
class ProgressionMarksPainter extends CustomPainter {
  const ProgressionMarksPainter({
    required this.geometry,
    required this.playingIndex,
    required this.isRtl,
    required this.color,
  });

  final MarkGeometry geometry;
  final int? playingIndex;
  final bool isRtl;
  final Color color;

  static const double minMarkWidth = 10;

  /// On each side of a mark, so that two that touch stay two.
  static const double _markInset = 1;
  static const double _markHeight = 16;
  static const double _playingMarkHeight = 20;
  static const double _markOpacity = 0.55;
  static const Radius _markCorner = Radius.circular(5);

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.height / 2;
    for (final (index, (:left, :right)) in geometry.marks.indexed) {
      final isPlaying = index == playingIndex;
      final height = isPlaying ? _playingMarkHeight : _markHeight;
      final start = left + _markInset;
      final end = right - _markInset;
      canvas.drawRRect(
        RRect.fromLTRBR(
          isRtl ? size.width - end : start,
          middle - height / 2,
          isRtl ? size.width - start : end,
          middle + height / 2,
          _markCorner,
        ),
        Paint()..color = isPlaying ? color : color.withValues(alpha: _markOpacity),
      );
    }
  }

  @override
  bool shouldRepaint(ProgressionMarksPainter old) =>
      old.playingIndex != playingIndex ||
      old.isRtl != isRtl ||
      old.color != color ||
      old.geometry.width != geometry.width ||
      !listEquals(old.geometry.marks, geometry.marks);
}

/// Where the song is now (`.pj-head`).
class ProgressionHeadPainter extends CustomPainter {
  ProgressionHeadPainter({
    required this.positionMs,
    required this.lengthMs,
    required this.isRtl,
    required this.color,
    required this.edgeColor,
  }) : super(repaint: positionMs);

  final ValueListenable<int> positionMs;
  final int lengthMs;
  final bool isRtl;
  final Color color;
  final Color edgeColor;

  static const double _width = 4;
  static const double _height = 28;
  static const double _edge = 2;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width * (positionMs.value / lengthMs).clamp(0.0, 1.0);
    final head = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(isRtl ? size.width - x : x, size.height / 2),
        width: _width,
        height: _height,
      ),
      const Radius.circular(_width / 2),
    );
    canvas
      ..drawRRect(head.inflate(_edge), Paint()..color = edgeColor)
      ..drawRRect(head, Paint()..color = color);
  }

  @override
  bool shouldRepaint(ProgressionHeadPainter old) =>
      old.positionMs != positionMs ||
      old.lengthMs != lengthMs ||
      old.isRtl != isRtl ||
      old.color != color ||
      old.edgeColor != edgeColor;
}
