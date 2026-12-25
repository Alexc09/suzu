import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../data/sound/eq_math.dart';
import 'eq_axis_labels.dart';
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
    required this.correction,
    required this.labelStyle,
    required this.axisLabels,
    required this.levelLabels,
    required this.hertzLabel,
    required this.distortsLabel,
    required this.headroomLabel,
  });

  final Color line;
  final Color muted;
  final Color grid;
  final Color error;

  /// The card behind the graph: the edge behind the line.
  final Color card;

  /// The AutoEq correction's dotted line.
  final Color correction;
  final TextStyle labelStyle;

  /// The frequency labels under the graph, with their frequencies.
  final List<(double hz, String text)> axisLabels;

  /// "+12", "0 dB", "−12" with their levels.
  final List<(double db, String text)> levelLabels;

  /// "Hz", before the frequencies.
  final String hertzLabel;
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

  /// The line's draw-in on open, 0…1.
  final double lineProgress;

  /// The fill's fade-in on open, 0…1.
  final double fillOpacity;
}

/// Paints the equalizer graph (design "Line", tonal-sound-graph.js).
class EqCurvePainter extends CustomPainter {
  EqCurvePainter({required this.frame, required this.style});

  final EqCurveFrame frame;
  final EqCurveStyle style;

  static const double _lineWidth = 3;

  /// The edge in card colour behind the line: it keeps the line clear of the fill and the grid.
  static const double _edgeWidth = 6;
  static const double _thinLineWidth = 1.5;
  static const double _zeroLineWidth = 1.5;
  static const double _ceilingWidth = 1.25;
  static const List<double> _gridDb = [12, 6, -6, -12];
  static const double _gridOpacity = 0.5;
  static const double _verticalGridOpacity = 0.28;
  static const double _zeroOpacity = 0.7;

  /// The fill at 0 dB and at ±[_fullFillDb].
  static const double _fillNearOpacity = 0.18;
  static const double _fillFarOpacity = 0.46;
  static const double _fullFillDb = 12;

  /// Equalizer off: everything that belongs to the curve is grey and this faint.
  static const double _offOpacity = 0.42;
  static const double _bandOpacity = 0.14;
  static const double _errorFillOpacity = 0.30;
  static const double _autoEqOpacity = 0.7;

  /// A correction this close to the curve is not drawn: one line says it.
  static const double _sameDb = 0.2;

  /// The dB words end this far left of the plot, on this baseline.
  static const double _levelLabelGap = 6;
  static const double _levelLabelDrop = 4;
  static const double _axisBaselineBelowPlot = 18;

  /// "Distorts above here" is below its line, so it does not cover the curve; "Headroom" above.
  static const double _ceilingLabelInset = 4;
  static const double _distortsLabelDrop = 16;
  static const double _headroomLabelLift = 6;
  static const double _ceilingLabelEdge = 5;

  Color get _line => frame.isEqOn ? style.line : style.muted;

  @override
  void paint(Canvas canvas, Size size) {
    final geometry = EqCurveGeometry(size);
    _paintGrid(canvas, geometry);
    canvas.save();
    canvas.clipRect(geometry.plotRect);
    if (!frame.isEqOn) {
      canvas.saveLayer(
        geometry.plotRect,
        Paint()..color = const Color(0xFF000000).withValues(alpha: _offOpacity),
      );
    }
    _paintCurve(canvas, geometry);
    if (!frame.isEqOn) canvas.restore();
    canvas.restore();
  }

  void _paintCurve(Canvas canvas, EqCurveGeometry geometry) {
    final zeroY = geometry.yOf(0);
    if (frame.ghost case final ghost?) {
      _stroke(canvas, _pathOf(ghost, geometry), style.muted, _thinLineWidth, dash: const [4, 5]);
    }
    if (frame.autoEqCurve case final autoEq? when !_isSameAsCurve(autoEq)) {
      _stroke(
        canvas,
        _pathOf(autoEq, geometry),
        style.correction.withValues(alpha: _autoEqOpacity),
        _thinLineWidth,
        dash: const [2, 4],
      );
    }
    if (frame.bandCurve case final band?) {
      canvas.drawPath(
        _areaOf(_pathOf(band, geometry), geometry, zeroY),
        Paint()..color = _line.withValues(alpha: _bandOpacity),
      );
    }
    final curvePath = _pathOf(frame.curve, geometry);
    _paintArea(canvas, curvePath, geometry, zeroY);
    _stroke(
      canvas,
      curvePath,
      style.card.withValues(alpha: frame.fillOpacity),
      _edgeWidth,
    );

    final ceilingY = geometry.yOf(-frame.preampDb);
    final clips =
        frame.isEqOn &&
        EqMath.peakOfCurve(frame.curve) + frame.preampDb > EqMath.headroomToleranceDb;
    final aboveCeiling = Rect.fromLTRB(
      0,
      0,
      geometry.size.width,
      ceilingY.clamp(0, geometry.size.height),
    );
    final drawnLine = _partOf(curvePath, frame.lineProgress);
    if (clips) {
      canvas.save();
      canvas.clipRect(aboveCeiling);
      canvas.drawPath(
        _areaOf(curvePath, geometry, ceilingY),
        Paint()..color = style.error.withValues(alpha: _errorFillOpacity),
      );
      canvas.restore();
    }
    _stroke(canvas, drawnLine, _line, _lineWidth);
    if (clips) {
      canvas.save();
      canvas.clipRect(aboveCeiling);
      _stroke(canvas, drawnLine, style.error, _lineWidth);
      canvas.restore();
    }
    if (frame.isAdvanced && frame.isEqOn && (clips || !frame.isPreampAuto)) {
      _paintCeiling(canvas, geometry, ceilingY, clips: clips);
    }
  }

  bool _isSameAsCurve(List<double> values) {
    for (var i = 0; i < values.length; i++) {
      if ((values[i] - frame.curve[i]).abs() >= _sameDb) return false;
    }
    return true;
  }

  /// The level above which the sound distorts.
  void _paintCeiling(Canvas canvas, EqCurveGeometry geometry, double y, {required bool clips}) {
    final plot = geometry.plotRect;
    final color = clips ? style.error : style.muted;
    _stroke(
      canvas,
      Path()
        ..moveTo(plot.left, y)
        ..lineTo(plot.right, y),
      color,
      _ceilingWidth,
      dash: const [6, 4],
    );
    final text = clips ? style.distortsLabel : style.headroomLabel;
    final baseline = Offset(
      plot.right - _ceilingLabelInset,
      clips ? y + _distortsLabelDrop : y - _headroomLabelLift,
    );
    final labelStyle = style.labelStyle.copyWith(fontWeight: FontWeight.w600);
    final edge = Paint()
      ..color = style.card
      ..style = PaintingStyle.stroke
      ..strokeWidth = _ceilingLabelEdge
      ..strokeJoin = StrokeJoin.round;
    _text(canvas, text, baseline, _withForeground(labelStyle, edge), alignEnd: true);
    _text(canvas, text, baseline, labelStyle.copyWith(color: color), alignEnd: true);
  }

  /// A text style can't have a colour and a foreground paint at once.
  static TextStyle _withForeground(TextStyle style, Paint foreground) => TextStyle(
    fontFamily: style.fontFamily,
    fontFamilyFallback: style.fontFamilyFallback,
    fontSize: style.fontSize,
    fontWeight: style.fontWeight,
    height: style.height,
    letterSpacing: style.letterSpacing,
    fontFeatures: style.fontFeatures,
    foreground: foreground,
  );

  void _paintGrid(Canvas canvas, EqCurveGeometry geometry) {
    final plot = geometry.plotRect;
    final gridPaint = Paint()
      ..color = style.grid.withValues(alpha: _gridOpacity)
      ..strokeWidth = 1;
    for (final db in _gridDb) {
      final y = geometry.yOf(db);
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), gridPaint);
    }
    final verticalPaint = Paint()
      ..color = style.grid.withValues(alpha: _verticalGridOpacity)
      ..strokeWidth = 1;
    for (final (hz, _) in style.axisLabels) {
      final x = geometry.xOf(hz);
      canvas.drawLine(Offset(x, plot.top), Offset(x, plot.bottom), verticalPaint);
    }
    final zeroY = geometry.yOf(0);
    canvas.drawLine(
      Offset(plot.left, zeroY),
      Offset(plot.right, zeroY),
      Paint()
        ..color = style.muted.withValues(alpha: _zeroOpacity)
        ..strokeWidth = _zeroLineWidth,
    );
    final wordsEnd = plot.left - _levelLabelGap;
    for (final (db, text) in style.levelLabels) {
      _text(
        canvas,
        text,
        Offset(wordsEnd, geometry.yOf(db) + _levelLabelDrop),
        style.labelStyle,
        alignEnd: true,
      );
    }
    final baseline = plot.bottom + _axisBaselineBelowPlot;
    _text(canvas, style.hertzLabel, Offset(wordsEnd, baseline), style.labelStyle, alignEnd: true);
    final centers = [for (final (hz, _) in style.axisLabels) geometry.xOf(hz)];
    final widths = [for (final (_, text) in style.axisLabels) _widthOf(text, style.labelStyle)];
    final middle = style.axisLabels.indexWhere((label) => label.$1 == EqAxisLabels.anchorHz);
    for (final index in EqAxisLabels.shown(centers, widths, anchor: middle)) {
      final text = style.axisLabels[index].$2;
      _text(canvas, text, Offset(centers[index], baseline), style.labelStyle, center: true);
    }
  }

  static double _widthOf(String text, TextStyle textStyle) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: textStyle),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  /// The fill from the curve to 0 dB: it grows stronger away from 0 dB, up and down.
  void _paintArea(Canvas canvas, Path curvePath, EqCurveGeometry geometry, double zeroY) {
    final far = _line.withValues(alpha: _fillFarOpacity * frame.fillOpacity);
    final near = _line.withValues(alpha: _fillNearOpacity * frame.fillOpacity);
    canvas.drawPath(
      _areaOf(curvePath, geometry, zeroY),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, geometry.yOf(_fullFillDb)),
          Offset(0, geometry.yOf(-_fullFillDb)),
          [far, near, far],
          const [0, 0.5, 1],
        ),
    );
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
    ..lineTo(geometry.plotRect.right, baseY)
    ..lineTo(geometry.plotRect.left, baseY)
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
