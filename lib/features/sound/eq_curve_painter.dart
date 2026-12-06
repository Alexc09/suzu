import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../data/sound/eq_math.dart';
import '../../platform/models.dart';
import 'eq_curve_geometry.dart';

/// The colours and words the painter needs, from the theme and the ARB file.
@immutable
class EqCurveStyle {
  const EqCurveStyle({
    required this.line,
    required this.muted,
    required this.grid,
    required this.error,
    required this.card,
    required this.labelStyle,
    required this.axisLabels,
    required this.levelLabels,
    required this.distortsLabel,
    required this.headroomLabel,
  });

  final Color line;
  final Color muted;
  final Color grid;
  final Color error;

  /// The card behind the graph: the ring around each point.
  final Color card;
  final TextStyle labelStyle;

  /// The frequency labels under the graph, with their frequencies.
  final List<(double hz, String text)> axisLabels;

  /// "+12", "0 dB", "−12" with their levels.
  final List<(double db, String text)> levelLabels;
  final String distortsLabel;
  final String headroomLabel;
}

/// Everything one frame of the graph shows.
@immutable
class EqCurveFrame {
  const EqCurveFrame({
    required this.curve,
    required this.ghost,
    required this.autoEqCurve,
    required this.bandCurve,
    required this.preampDb,
    required this.isEqOn,
    required this.isAdvanced,
    required this.isPreampAuto,
    required this.points,
    required this.selectedPoint,
    required this.removingPoint,
    required this.lineProgress,
    required this.fillOpacity,
  });

  /// The shown curve (mid-morph values), one per grid frequency.
  final List<double> curve;

  /// The curve the equalizer would play, drawn dashed while it is off.
  final List<double>? ghost;

  /// The AutoEq correction alone, dotted (Advanced).
  final List<double>? autoEqCurve;

  /// The selected point's own band, shaded (Advanced).
  final List<double>? bandCurve;
  final double preampDb;
  final bool isEqOn;
  final bool isAdvanced;
  final bool isPreampAuto;
  final List<EqPoint> points;
  final int? selectedPoint;

  /// The point dragged off the graph (it goes on release).
  final int? removingPoint;

  /// The line's draw-in on open, 0…1.
  final double lineProgress;

  /// The fill's fade-in on open, 0…1.
  final double fillOpacity;
}

/// Paints the equalizer graph (spec §2 "EQ curve"; design tonal-sound.js `drawGraph`).
class EqCurvePainter extends CustomPainter {
  EqCurvePainter({required this.frame, required this.style});

  final EqCurveFrame frame;
  final EqCurveStyle style;

  static const double _lineWidth = 3;
  static const double _thinLineWidth = 1.5;
  static const double _zeroLineWidth = 1.25;
  static const List<double> _gridDb = [12, 6, -6, -12];
  static const double _gridOpacity = 0.45;
  static const double _verticalGridOpacity = 0.22;
  static const double _zeroOpacity = 0.55;
  static const double _fillTopOpacity = 0.30;
  static const double _fillBottomOpacity = 0.03;
  static const double _offFillFactor = 0.25;
  static const double _offLineOpacity = 0.6;
  static const double _bandOpacity = 0.14;
  static const double _errorFillOpacity = 0.30;
  static const double _ghostOpacity = 0.6;
  static const double _autoEqOpacity = 0.7;
  static const double _ceilingOpacity = 0.7;
  static const double _labelInset = 4;
  static const double _labelLift = 4;
  static const double _axisBaselineBelowPlot = 17;
  static const double _ceilingLabelLift = 5;
  static const double _dotRadius = 8;
  static const double _selectedDotRadius = 11;
  static const double _removingDotRadius = 7;
  static const double _ringWidth = 3;
  static const double _haloWidth = 10;
  static const double _haloOpacity = 0.22;
  static const double _removingOpacity = 0.7;

  @override
  void paint(Canvas canvas, Size size) {
    final geometry = EqCurveGeometry(size);
    final zeroY = geometry.yOf(0);
    _paintGrid(canvas, geometry, zeroY);
    canvas.save();
    canvas.clipRect(geometry.plotRect);
    final ghost = frame.ghost;
    if (ghost != null) {
      _stroke(
        canvas,
        _pathOf(ghost, geometry),
        style.muted.withValues(alpha: _ghostOpacity),
        _thinLineWidth,
        dash: const [4, 5],
      );
    }
    final autoEq = frame.autoEqCurve;
    if (autoEq != null) {
      _stroke(
        canvas,
        _pathOf(autoEq, geometry),
        style.line.withValues(alpha: _autoEqOpacity),
        _thinLineWidth,
        dash: const [2, 4],
      );
    }
    final band = frame.bandCurve;
    if (band != null) {
      canvas.drawPath(
        _areaOf(_pathOf(band, geometry), geometry, zeroY),
        Paint()..color = style.line.withValues(alpha: _bandOpacity),
      );
    }
    final curvePath = _pathOf(frame.curve, geometry);
    _paintArea(canvas, curvePath, geometry, zeroY);
    final ceilingDb = -frame.preampDb;
    final ceilingY = geometry.yOf(ceilingDb);
    final clips =
        frame.isEqOn &&
        EqMath.peakOfCurve(frame.curve) + frame.preampDb > EqMath.headroomToleranceDb;
    final aboveCeiling = Rect.fromLTRB(0, 0, size.width, ceilingY.clamp(0, size.height));
    if (clips) {
      canvas.save();
      canvas.clipRect(aboveCeiling);
      canvas.drawPath(
        _areaOf(curvePath, geometry, ceilingY),
        Paint()..color = style.error.withValues(alpha: _errorFillOpacity),
      );
      canvas.restore();
    }
    if (frame.isAdvanced && frame.isEqOn && (clips || !frame.isPreampAuto)) {
      final color = clips ? style.error : style.muted.withValues(alpha: _ceilingOpacity);
      _stroke(
        canvas,
        Path()
          ..moveTo(0, ceilingY)
          ..lineTo(size.width, ceilingY),
        color,
        _zeroLineWidth,
        dash: const [6, 4],
      );
      _text(
        canvas,
        clips ? style.distortsLabel : style.headroomLabel,
        Offset(size.width - _labelInset, ceilingY - _ceilingLabelLift),
        style.labelStyle.copyWith(color: color, fontWeight: FontWeight.w600),
        alignEnd: true,
      );
    }
    final lineColor = frame.isEqOn ? style.line : style.muted.withValues(alpha: _offLineOpacity);
    final drawnLine = _partOf(curvePath, frame.lineProgress);
    _stroke(canvas, drawnLine, lineColor, _lineWidth);
    if (clips) {
      canvas.save();
      canvas.clipRect(aboveCeiling);
      _stroke(canvas, drawnLine, style.error, _lineWidth);
      canvas.restore();
    }
    canvas.restore();
    if (frame.isAdvanced) _paintPoints(canvas, geometry);
  }

  void _paintGrid(Canvas canvas, EqCurveGeometry geometry, double zeroY) {
    final size = geometry.size;
    final gridPaint = Paint()
      ..color = style.grid.withValues(alpha: _gridOpacity)
      ..strokeWidth = 1;
    for (final db in _gridDb) {
      final y = geometry.yOf(db);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    final verticalPaint = Paint()
      ..color = style.grid.withValues(alpha: _verticalGridOpacity)
      ..strokeWidth = 1;
    final plot = geometry.plotRect;
    for (final (hz, _) in style.axisLabels) {
      final x = geometry.xOf(hz);
      canvas.drawLine(Offset(x, plot.top), Offset(x, plot.bottom), verticalPaint);
    }
    canvas.drawLine(
      Offset(0, zeroY),
      Offset(size.width, zeroY),
      Paint()
        ..color = style.muted.withValues(alpha: _zeroOpacity)
        ..strokeWidth = _zeroLineWidth,
    );
    for (final (db, text) in style.levelLabels) {
      _text(canvas, text, Offset(_labelInset, geometry.yOf(db) - _labelLift), style.labelStyle);
    }
    final baseline = plot.bottom + _axisBaselineBelowPlot;
    for (final (hz, text) in style.axisLabels) {
      _text(canvas, text, Offset(geometry.xOf(hz), baseline), style.labelStyle, center: true);
    }
  }

  void _paintArea(Canvas canvas, Path curvePath, EqCurveGeometry geometry, double zeroY) {
    final factor = frame.fillOpacity * (frame.isEqOn ? 1 : _offFillFactor);
    if (factor <= 0) return;
    final plot = geometry.plotRect;
    canvas.drawPath(
      _areaOf(curvePath, geometry, zeroY),
      Paint()
        ..shader = ui.Gradient.linear(plot.topCenter, plot.bottomCenter, [
          style.line.withValues(alpha: _fillTopOpacity * factor),
          style.line.withValues(alpha: _fillBottomOpacity * factor),
        ]),
    );
  }

  void _paintPoints(Canvas canvas, EqCurveGeometry geometry) {
    for (final (index, point) in frame.points.indexed) {
      final center = geometry.pointAt(point.frequencyHz, point.gainDb);
      final isSelected = index == frame.selectedPoint;
      final isRemoving = index == frame.removingPoint;
      final radius = isRemoving
          ? _removingDotRadius
          : isSelected
          ? _selectedDotRadius
          : _dotRadius;
      if (isSelected && !isRemoving) {
        canvas.drawCircle(
          center,
          radius + _ringWidth + _haloWidth / 2,
          Paint()
            ..color = style.line.withValues(alpha: _haloOpacity)
            ..style = PaintingStyle.stroke
            ..strokeWidth = _haloWidth,
        );
      }
      canvas.drawCircle(center, radius + _ringWidth, Paint()..color = style.card);
      canvas.drawCircle(
        center,
        radius,
        Paint()..color = isRemoving ? style.error.withValues(alpha: _removingOpacity) : style.line,
      );
    }
  }

  Path _pathOf(List<double> values, EqCurveGeometry geometry) {
    final path = Path();
    for (final (index, db) in values.indexed) {
      final offset = geometry.pointAt(EqMath.grid[index], db);
      index == 0 ? path.moveTo(offset.dx, offset.dy) : path.lineTo(offset.dx, offset.dy);
    }
    return path;
  }

  Path _areaOf(Path curve, EqCurveGeometry geometry, double baseY) => Path.from(curve)
    ..lineTo(geometry.size.width, baseY)
    ..lineTo(0, baseY)
    ..close();

  Path _partOf(Path path, double progress) {
    if (progress >= 1) return path;
    final part = Path();
    for (final metric in path.computeMetrics()) {
      part.addPath(metric.extractPath(0, metric.length * progress), Offset.zero);
    }
    return part;
  }

  void _stroke(Canvas canvas, Path path, Color color, double width, {List<double>? dash}) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (dash == null) {
      canvas.drawPath(path, paint);
      return;
    }
    final dashed = Path();
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      var isOn = true;
      var dashIndex = 0;
      while (distance < metric.length) {
        final length = dash[dashIndex % dash.length];
        if (isOn) dashed.addPath(metric.extractPath(distance, distance + length), Offset.zero);
        distance += length;
        isOn = !isOn;
        dashIndex++;
      }
    }
    canvas.drawPath(dashed, paint..strokeCap = StrokeCap.butt);
  }

  void _text(
    Canvas canvas,
    String text,
    Offset baseline,
    TextStyle textStyle, {
    bool center = false,
    bool alignEnd = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: textStyle),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final ascent = painter.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    final dx = center
        ? baseline.dx - painter.width / 2
        : alignEnd
        ? baseline.dx - painter.width
        : baseline.dx;
    painter.paint(canvas, Offset(dx, baseline.dy - ascent));
    painter.dispose();
  }

  @override
  bool shouldRepaint(EqCurvePainter oldDelegate) =>
      oldDelegate.frame != frame || oldDelegate.style != style;
}
