import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_motion.dart';
import '../../core/theme/card_text.dart';

/// A word under the chart: under column [index], or starting at its left edge.
typedef ChartTick = ({int index, String text, bool startsAtColumn});

@immutable
class ColumnChartColors {
  const ColumnChartColors({
    required this.column,
    required this.strongColumn,
    required this.label,
    required this.strongLabel,
    required this.line,
  });

  final Color column;

  /// The tallest column, or the one being read.
  final Color strongColumn;
  final Color label;
  final Color strongLabel;
  final Color line;

  @override
  bool operator ==(Object other) =>
      other is ColumnChartColors &&
      other.column == column &&
      other.strongColumn == strongColumn &&
      other.label == label &&
      other.strongLabel == strongLabel &&
      other.line == line;

  @override
  int get hashCode => Object.hash(column, strongColumn, label, strongLabel, line);
}

/// Columns of listening time from one baseline (tonal-stats.js `columns`). With [hasGrid] there are
/// lines at 0, half and full, each with its time at the right; without it every column carries its
/// own time.
class StatsColumnChart extends StatelessWidget {
  const StatsColumnChart({
    super.key,
    required this.valuesMs,
    required this.ticks,
    required this.timeText,
    required this.maxColumnWidth,
    required this.hasGrid,
    required this.colors,
    required this.entrance,
    this.readIndex,
    this.onRead,
  });

  final List<int> valuesMs;
  final List<ChartTick> ticks;
  final String Function(int playedMs) timeText;
  final double maxColumnWidth;
  final bool hasGrid;
  final ColumnChartColors colors;

  /// 0 to 1 over [entranceDuration]: the columns grow from the left to the right.
  final Animation<double> entrance;

  /// The column the user tapped; null highlights the tallest.
  final int? readIndex;
  final ValueChanged<int>? onRead;

  /// Columns start within 260 ms and grow for 460 ms, after a pause of 120 ms.
  static const Duration entranceDuration = Duration(milliseconds: 840);

  /// Room at the right for the grid's times.
  static const double gridGutter = 46;

  /// Labels follow the phone's text size up to this: more would not fit under the columns.
  static const double _largestLabelScale = 1.3;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: _largestLabelScale);
    return LayoutBuilder(
      builder: (context, constraints) {
        final slot = (constraints.maxWidth - (hasGrid ? gridGutter : 0)) / valuesMs.length;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTapUp: onRead == null
              ? null
              : (details) {
                  final index = (details.localPosition.dx / slot).floor();
                  if (index >= 0 && index < valuesMs.length) onRead!(index);
                },
          child: CustomPaint(
            size: constraints.biggest,
            painter: _ColumnPainter(chart: this, slot: slot, scaler: scaler),
          ),
        );
      },
    );
  }
}

/// The top of the scale in minutes: the first round time that fits [minutes].
int chartScaleTop(double minutes) {
  const tops = [10, 20, 30, 40, 60, 120, 180, 240, 360, 480, 720, 1440];
  for (final top in tops) {
    if (top >= minutes) return top;
  }
  return (minutes / tops.last).ceil() * tops.last;
}

class _ColumnPainter extends CustomPainter {
  _ColumnPainter({required this.chart, required this.slot, required this.scaler})
    : super(repaint: chart.entrance);

  final StatsColumnChart chart;
  final double slot;
  final TextScaler scaler;

  static const double _columnGap = 2;
  static const double _cornerRadius = 4;
  static const double _shortestColumn = 3;
  static const double _captionGap = 4;
  static const double _tickGap = 5;
  static const int _threeHours = 180;

  static const double _axisFadeMs = 260;
  static const double _columnDelayMs = 120;
  static const double _columnSpreadMs = 260;
  static const double _columnGrowMs = 460;
  static const double _captionDelayMs = 560;
  static const double _captionFadeMs = 240;

  double get _elapsedMs =>
      chart.entrance.value * StatsColumnChart.entranceDuration.inMilliseconds;

  static double _part(double elapsed, double duration) => (elapsed / duration).clamp(0.0, 1.0);

  @override
  void paint(Canvas canvas, Size size) {
    final values = chart.valuesMs;
    final lineHeight = scaler.scale(14);
    final hasTwoLines = chart.ticks.any((tick) => tick.text.contains('\n'));
    final top = chart.hasGrid ? 8.0 : lineHeight + 8;
    final base = size.height - lineHeight * (hasTwoLines ? 2 : 1) - 8;
    final largest = values.reduce(math.max);
    final peak = values.indexOf(largest);
    final scaleTop = chart.hasGrid
        ? chartScaleTop(largest / Duration.millisecondsPerMinute) * Duration.millisecondsPerMinute
        : math.max(largest, 1);

    final axisOpacity = Curves.easeOut.transform(_part(_elapsedMs, _axisFadeMs));
    _paintLines(canvas, size, top, base, scaleTop, axisOpacity);

    final columnWidth = math.min(chart.maxColumnWidth, slot - _columnGap);
    final strong = chart.readIndex ?? peak;
    for (var i = 0; i < values.length; i++) {
      final left = i * slot + (slot - columnWidth) / 2;
      final height = values[i] / scaleTop * (base - top);
      if (values[i] > 0) {
        final delay = _columnDelayMs + i * _columnSpreadMs / values.length;
        final grown = AppMotion.standard.curve.transform(_part(_elapsedMs - delay, _columnGrowMs));
        _paintColumn(
          canvas,
          Rect.fromLTWH(left, base, columnWidth, math.max(height, _shortestColumn) * grown),
          i == strong ? chart.colors.strongColumn : chart.colors.column,
        );
      }
      if (!chart.hasGrid) {
        _paintText(
          canvas,
          chart.timeText(values[i]),
          at: Offset(left + columnWidth / 2, base - height - _captionGap - lineHeight),
          align: TextAlign.center,
          style: i == peak ? StatsCardText.chartPeakLabel : StatsCardText.chartLabel,
          color: i == peak ? chart.colors.strongLabel : chart.colors.label,
          opacity: Curves.easeOut.transform(_part(_elapsedMs - _captionDelayMs, _captionFadeMs)),
          maxWidth: slot,
        );
      }
    }
    for (final tick in chart.ticks) {
      final lines = tick.text.split('\n');
      for (var line = 0; line < lines.length; line++) {
        _paintText(
          canvas,
          lines[line],
          at: Offset(
            (tick.index + (tick.startsAtColumn ? 0 : 0.5)) * slot,
            base + _tickGap + line * lineHeight,
          ),
          align: tick.startsAtColumn ? TextAlign.left : TextAlign.center,
          style: StatsCardText.chartLabel,
          color: chart.colors.label,
          opacity: axisOpacity,
          maxWidth: tick.startsAtColumn ? double.infinity : slot,
        );
      }
    }
  }

  /// Lines at 0, half and full; at every hour when the top is 3 hours.
  void _paintLines(
    Canvas canvas,
    Size size,
    double top,
    double base,
    int scaleTop,
    double opacity,
  ) {
    final line = Paint()
      ..color = chart.colors.line.withValues(alpha: chart.colors.line.a * opacity)
      ..strokeWidth = 1;
    if (!chart.hasGrid) {
      canvas.drawLine(Offset(0, base), Offset(size.width, base), line);
      return;
    }
    final isThreeHours = scaleTop == _threeHours * Duration.millisecondsPerMinute;
    final parts = isThreeHours ? 3 : 2;
    for (var i = 0; i <= parts; i++) {
      final value = scaleTop * i ~/ parts;
      final y = base - (base - top) * i / parts;
      canvas.drawLine(Offset(0, y), Offset(size.width - StatsColumnChart.gridGutter, y), line);
      _paintText(
        canvas,
        value == 0 ? '0' : chart.timeText(value),
        at: Offset(size.width, y - scaler.scale(14) / 2),
        align: TextAlign.right,
        style: StatsCardText.chartLabel,
        color: chart.colors.label,
        opacity: opacity,
        maxWidth: StatsColumnChart.gridGutter - 2,
      );
    }
  }

  /// [box] hangs down from the baseline; the column stands on it.
  void _paintColumn(Canvas canvas, Rect box, Color color) {
    final radius = Radius.circular(math.min(_cornerRadius, math.min(box.width / 2, box.height)));
    canvas.drawRRect(
      RRect.fromLTRBAndCorners(
        box.left,
        box.top - box.height,
        box.right,
        box.top,
        topLeft: radius,
        topRight: radius,
      ),
      Paint()..color = color,
    );
  }

  /// Draws [text] on one line, smaller when it is wider than [maxWidth].
  void _paintText(
    Canvas canvas,
    String text, {
    required Offset at,
    required TextAlign align,
    required TextStyle style,
    required Color color,
    required double opacity,
    required double maxWidth,
  }) {
    if (opacity <= 0) return;
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: style.copyWith(color: color.withValues(alpha: color.a * opacity)),
      ),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final shrink = math.min(1.0, maxWidth / painter.width);
    final width = painter.width * shrink;
    final left = switch (align) {
      TextAlign.center => at.dx - width / 2,
      TextAlign.right => at.dx - width,
      _ => at.dx,
    };
    canvas
      ..save()
      ..translate(left, at.dy + painter.height * (1 - shrink) / 2)
      ..scale(shrink);
    painter.paint(canvas, Offset.zero);
    canvas.restore();
    painter.dispose();
  }

  @override
  bool shouldRepaint(_ColumnPainter oldDelegate) =>
      oldDelegate.slot != slot ||
      oldDelegate.scaler != scaler ||
      oldDelegate.chart.colors != chart.colors ||
      oldDelegate.chart.readIndex != chart.readIndex ||
      oldDelegate.chart.valuesMs != chart.valuesMs;
}
