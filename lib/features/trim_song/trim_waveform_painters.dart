import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'trim_selection.dart';
import 'trim_viewport.dart';
import 'waveform_bars.dart';

/// How strong the bars are that are cut or outside the view (`.tr-dim`).
const double _dimAlpha = 0.26;

const double _minBarHeight = 2;

/// Draws the bars of a part of the song into [area].
void _paintBars(
  Canvas canvas,
  Rect area,
  WaveformBars bars, {
  required double fromMs,
  required double spanMs,
  required Color color,
}) {
  final path = Path();
  for (final bar in bars.between(fromMs: fromMs, spanMs: spanMs, width: area.width)) {
    path.addRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(area.left + bar.x, area.center.dy),
          width: bar.width,
          height: math.max(_minBarHeight, bar.level * area.height),
        ),
        Radius.circular(bar.width / 2),
      ),
    );
  }
  canvas
    ..save()
    ..clipRect(area)
    ..drawPath(path, Paint()..color = color)
    ..restore();
}

/// The waveform (`.tr-wave`): the part in view, the kept part in primary between two lines, the
/// cut parts grey and hatched.
class TrimWavePainter extends CustomPainter {
  TrimWavePainter({
    required this.bars,
    required this.selection,
    required this.viewport,
    required this.isKeptDragged,
    required this.colors,
  });

  final WaveformBars bars;
  final TrimSelection selection;
  final TrimViewport viewport;
  final bool isKeptDragged;
  final ColorScheme colors;

  static const double _radius = 12;
  static const double _barsInset = 10;
  static const double _lineHeight = 3;
  static const double _keptAlpha = 0.09;
  static const double _keptDraggedAlpha = 0.16;
  static const double _hatchAlpha = 0.09;
  static const double _hatchWidth = 2;
  static const double _hatchStep = 8;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    final left = viewport.fractionOf(selection.startMs).clamp(0.0, 1.0) * size.width;
    final right = viewport.fractionOf(selection.endMs).clamp(0.0, 1.0) * size.width;
    final outline = RRect.fromRectAndRadius(box, const Radius.circular(_radius));
    final area = Rect.fromLTRB(0, _barsInset, size.width, size.height - _barsInset);
    final kept = Rect.fromLTRB(left, 0, right, size.height);

    canvas.drawRRect(outline, Paint()..color = colors.surfaceContainer);
    void bars(Color color) => _paintBars(
      canvas,
      area,
      this.bars,
      fromMs: viewport.fromMs,
      spanMs: viewport.spanMs,
      color: color,
    );
    bars(colors.onSurface.withValues(alpha: _dimAlpha));
    canvas
      ..save()
      ..clipRect(kept);
    bars(colors.primary);
    canvas
      ..restore()
      ..save()
      ..clipRRect(outline);
    _hatch(canvas, Rect.fromLTRB(0, 0, left, size.height));
    _hatch(canvas, Rect.fromLTRB(right, 0, size.width, size.height));
    canvas.restore();

    if (kept.width <= 0) return;
    final line = Paint()..color = colors.primary;
    canvas
      ..drawRect(
        kept,
        Paint()
          ..color = colors.primary.withValues(
            alpha: isKeptDragged ? _keptDraggedAlpha : _keptAlpha,
          ),
      )
      ..drawRect(Rect.fromLTWH(left, 0, kept.width, _lineHeight), line)
      ..drawRect(Rect.fromLTWH(left, size.height - _lineHeight, kept.width, _lineHeight), line);
  }

  /// Lines leaning right, 2 wide and 8 apart, counted from the part's top left corner.
  void _hatch(Canvas canvas, Rect part) {
    if (part.width <= 0) return;
    final paint = Paint()
      ..color = colors.onSurface.withValues(alpha: _hatchAlpha)
      ..strokeWidth = _hatchWidth;
    canvas
      ..save()
      ..clipRect(part);
    final reach = part.width + part.height;
    for (
      var along = _hatchWidth / 2;
      along * math.sqrt2 < reach + part.height;
      along += _hatchStep
    ) {
      final x = part.left + along * math.sqrt2;
      canvas.drawLine(Offset(x, part.top), Offset(x - part.height, part.bottom), paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(TrimWavePainter old) =>
      old.bars != bars ||
      old.selection != selection ||
      old.viewport != viewport ||
      old.isKeptDragged != isKeptDragged ||
      old.colors != colors;
}

/// The playhead and the two handles over the waveform. A part out of view is not drawn.
class TrimMarkersPainter extends CustomPainter {
  TrimMarkersPainter({
    required this.selection,
    required this.viewport,
    required this.playheadMs,
    required this.isPlaying,
    required this.colors,
  });

  final TrimSelection selection;
  final TrimViewport viewport;
  final double playheadMs;
  final bool isPlaying;
  final ColorScheme colors;

  static const double _restingAlpha = 0.45;
  static const double _playheadWidth = 2;
  static const double _playheadOverhang = 4;
  static const double _dotRadius = 5;
  static const double _dotMiddle = -2;
  static const double _lineWidth = 4;
  static const Size _tab = Size(16, 44);
  static const Radius _outerCorner = Radius.circular(8);
  static const Radius _innerCorner = Radius.circular(2);
  static const double _gripWidth = 4;
  static const double _gripHeight = 16;
  static const double _gripLine = 1.5;
  static const double _gripAlpha = 0.85;

  @override
  void paint(Canvas canvas, Size size) {
    if (viewport.contains(playheadMs)) _paintPlayhead(canvas, size);
    for (final edge in TrimEdge.values) {
      final ms = selection.msOf(edge);
      if (viewport.contains(ms)) {
        _paintHandle(canvas, size, viewport.fractionOf(ms) * size.width, edge);
      }
    }
  }

  void _paintPlayhead(Canvas canvas, Size size) {
    final x = viewport.fractionOf(playheadMs) * size.width;
    // One shape, so the dot and the line don't add up where they cross.
    final shape = Path.combine(
      PathOperation.union,
      Path()..addRRect(
        RRect.fromLTRBR(
          x - _playheadWidth / 2,
          -_playheadOverhang,
          x + _playheadWidth / 2,
          size.height + _playheadOverhang,
          const Radius.circular(_playheadWidth / 2),
        ),
      ),
      Path()..addOval(Rect.fromCircle(center: Offset(x, _dotMiddle), radius: _dotRadius)),
    );
    canvas.drawPath(
      shape,
      Paint()..color = colors.onSurface.withValues(alpha: isPlaying ? 1 : _restingAlpha),
    );
  }

  void _paintHandle(Canvas canvas, Size size, double x, TrimEdge edge) {
    final isStart = edge == TrimEdge.start;
    final fill = Paint()..color = colors.primary;
    final middle = size.height / 2;
    final tab = Rect.fromLTWH(
      isStart ? x - _tab.width : x,
      middle - _tab.height / 2,
      _tab.width,
      _tab.height,
    );
    RRect rounded(Rect box, Radius outer, Radius inner) => RRect.fromRectAndCorners(
      box,
      topLeft: isStart ? outer : inner,
      bottomLeft: isStart ? outer : inner,
      topRight: isStart ? inner : outer,
      bottomRight: isStart ? inner : outer,
    );
    final line = Rect.fromLTWH(x - _lineWidth / 2, 0, _lineWidth, size.height);
    canvas
      ..drawRRect(rounded(line, _innerCorner, Radius.zero), fill)
      ..drawRRect(rounded(tab, _outerCorner, _innerCorner), fill);
    final grip = Paint()..color = colors.onPrimary.withValues(alpha: _gripAlpha);
    for (final left in [-_gripWidth / 2, _gripWidth / 2 - _gripLine]) {
      canvas.drawRect(
        Rect.fromLTWH(tab.center.dx + left, middle - _gripHeight / 2, _gripLine, _gripHeight),
        grip,
      );
    }
  }

  @override
  bool shouldRepaint(TrimMarkersPainter old) =>
      old.selection != selection ||
      old.viewport != viewport ||
      old.playheadMs != playheadMs ||
      old.isPlaying != isPlaying ||
      old.colors != colors;
}

/// The strip with the whole song (`.tr-over`): the kept part in primary.
class TrimStripPainter extends CustomPainter {
  TrimStripPainter({required this.bars, required this.selection, required this.colors});

  final WaveformBars bars;
  final TrimSelection selection;
  final ColorScheme colors;

  static const double _inset = 10;
  static const double _radius = 8;
  static const double _barsInset = 14;
  static const double _keptRadius = 4;
  static const double _keptAlpha = 0.24;

  @override
  void paint(Canvas canvas, Size size) {
    final duration = math.max(1, selection.durationMs);
    double xOf(int ms) => ms / duration * size.width;
    final bottom = size.height - _inset;
    canvas.drawRRect(
      RRect.fromLTRBR(0, _inset, size.width, bottom, const Radius.circular(_radius)),
      Paint()..color = colors.surfaceContainer,
    );
    _paintBars(
      canvas,
      Rect.fromLTRB(0, _barsInset, size.width, size.height - _barsInset),
      bars,
      fromMs: 0,
      spanMs: duration.toDouble(),
      color: colors.onSurface.withValues(alpha: _dimAlpha),
    );
    canvas.drawRRect(
      RRect.fromLTRBR(
        xOf(selection.startMs),
        _inset,
        xOf(selection.endMs),
        bottom,
        const Radius.circular(_keptRadius),
      ),
      Paint()..color = colors.primary.withValues(alpha: _keptAlpha),
    );
  }

  @override
  bool shouldRepaint(TrimStripPainter old) =>
      old.bars != bars || old.selection != selection || old.colors != colors;
}
