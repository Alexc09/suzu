import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../theme/app_theme.dart';

/// The design's value slider (spec §2 "Value slider (speed / pitch)"): a 16-high track, a fill
/// from the normal value to the current one, a dot on the normal value, a 4 × 40 bar thumb in a 48
/// high slider area, and 11/14 tick labels pulled 6 up under it (design `.snd-sl`). Built on Flutter's [Slider], so dragging, tapping, keys and the screen
/// reader work as usual.
class ValueSlider extends StatelessWidget {
  const ValueSlider({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.normalValue,
    required this.marks,
    required this.markLabel,
    required this.valueText,
    required this.backgroundColor,
    required this.onChanged,
    required this.onChangeEnd,
  });

  /// The screen reader's name for the slider ("Speed").
  final String label;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final double normalValue;
  final List<double> marks;
  final String Function(double mark) markLabel;

  /// What the screen reader says for a value ("1.25×").
  final String Function(double value) valueText;

  /// The card's colour: the thumb's gap ring is drawn in it.
  final Color backgroundColor;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;

  static const double _trackHeight = 16;
  static const double _thumbHeight = 40;
  static const double _sliderHeight = 48;

  /// Design `.snd-sl-ends { margin-top: -6px; font-size: 11px; line-height: 14px }`.
  static const double _markOverlap = 6;
  static const double _markFontSize = 11;
  static const double _markLineHeight = 14;

  double _fraction(double v) => (v - min) / (max - min);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final markStyle = Theme.of(context).textTheme.bodySmall!.copyWith(
      color: colors.onSurfaceVariant,
      fontSize: _markFontSize,
      height: _markLineHeight / _markFontSize,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: _trackHeight,
            trackShape: _NormalFillTrackShape(
              normalFraction: _fraction(normalValue),
              fillColor: colors.primary,
              trackColor: colors.surfaceContainerHighest,
              normalDotColor: colors.onSurfaceVariant,
            ),
            thumbShape: _BarThumbShape(
              color: colors.primary,
              gapColor: backgroundColor,
              height: _thumbHeight,
            ),
            overlayShape: SliderComponentShape.noOverlay,
            tickMarkShape: SliderTickMarkShape.noTickMark,
            showValueIndicator: ShowValueIndicator.never,
          ),
          child: Semantics(
            label: label,
            child: SizedBox(
              height: _sliderHeight,
              child: Slider(
                value: value,
                min: min,
                max: max,
                divisions: divisions,
                padding: EdgeInsets.zero,
                semanticFormatterCallback: valueText,
                onChanged: onChanged,
                onChangeEnd: onChangeEnd,
              ),
            ),
          ),
        ),
        ExcludeSemantics(
          // The marks reach 6 up into the slider area, so they take 6 less room below it.
          child: _PulledUp(
            by: _markOverlap,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final inset = _BarThumbShape.width / 2;
                final width = constraints.maxWidth - 2 * inset;
                return SizedBox(
                  height: markStyle.fontSize! * (markStyle.height ?? 1.4),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      for (final mark in marks)
                        _MarkLabel(
                          x: inset + width * (isRtl ? 1 - _fraction(mark) : _fraction(mark)),
                          // The end labels stay inside the slider instead of centring on the end.
                          anchor: mark == min
                              ? (isRtl ? 1.0 : 0.0)
                              : mark == max
                              ? (isRtl ? 0.0 : 1.0)
                              : 0.5,
                          text: markLabel(mark),
                          style: mark == normalValue
                              ? markStyle.copyWith(
                                  color: colors.onSurface,
                                  fontWeight: FontWeight.w600,
                                )
                              : markStyle,
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// Lays [child] out at its own height but takes [by] less room, painted [by] higher.
class _PulledUp extends SingleChildRenderObjectWidget {
  const _PulledUp({required this.by, required super.child});

  final double by;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderPulledUp(by);

  @override
  void updateRenderObject(BuildContext context, _RenderPulledUp renderObject) =>
      renderObject.by = by;
}

class _RenderPulledUp extends RenderShiftedBox {
  _RenderPulledUp(this._by) : super(null);

  double _by;
  set by(double value) {
    if (value == _by) return;
    _by = value;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    child.layout(constraints.copyWith(minHeight: 0), parentUsesSize: true);
    (child.parentData! as BoxParentData).offset = Offset(0, -_by);
    size = constraints.constrain(Size(child.size.width, math.max(0, child.size.height - _by)));
  }
}

class _MarkLabel extends StatelessWidget {
  const _MarkLabel({
    required this.x,
    required this.anchor,
    required this.text,
    required this.style,
  });

  final double x;

  /// 0 = the label starts at [x], 0.5 = centred on it, 1 = ends at it.
  final double anchor;
  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Positioned(
    left: x,
    top: 0,
    child: FractionalTranslation(
      translation: Offset(-anchor, 0),
      child: Text(text, maxLines: 1, style: style),
    ),
  );
}

/// The track, with the fill running from the normal value to the thumb in either direction.
class _NormalFillTrackShape extends SliderTrackShape with BaseSliderTrackShape {
  const _NormalFillTrackShape({
    required this.normalFraction,
    required this.fillColor,
    required this.trackColor,
    required this.normalDotColor,
  });

  final double normalFraction;
  final Color fillColor;
  final Color trackColor;
  final Color normalDotColor;

  static const Radius _trackRadius = Radius.circular(8);
  static const Radius _fillRadius = Radius.circular(4);
  static const double _normalDotRadius = 2;

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isEnabled = false,
    bool isDiscrete = false,
    required TextDirection textDirection,
  }) {
    final track = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
      isEnabled: isEnabled,
      isDiscrete: isDiscrete,
    );
    final canvas = context.canvas;
    canvas.drawRRect(RRect.fromRectAndRadius(track, _trackRadius), Paint()..color = trackColor);
    final normalX = textDirection == TextDirection.ltr
        ? track.left + normalFraction * track.width
        : track.right - normalFraction * track.width;
    final fill = Rect.fromLTRB(
      math.min(normalX, thumbCenter.dx),
      track.top,
      math.max(normalX, thumbCenter.dx),
      track.bottom,
    );
    canvas.drawRRect(RRect.fromRectAndRadius(fill, _fillRadius), Paint()..color = fillColor);
    canvas.drawCircle(
      Offset(normalX, track.center.dy),
      _normalDotRadius,
      Paint()..color = normalDotColor,
    );
  }
}

/// A 4 × 44 bar (8 wide while dragged) with a 5 dp gap ring in the card's colour.
class _BarThumbShape extends SliderComponentShape {
  const _BarThumbShape({required this.color, required this.gapColor, required this.height});

  static const double width = 4;
  static const double _draggedExtraWidth = 4;
  static const double _gap = 5;
  static const Radius _radius = Radius.circular(4);

  final Color color;
  final Color gapColor;
  final double height;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => Size(width, height);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final barWidth = width + _draggedExtraWidth * activationAnimation.value;
    final canvas = context.canvas;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: barWidth + 2 * _gap, height: height),
        _radius,
      ),
      Paint()..color = gapColor,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: barWidth, height: height),
        _radius,
      ),
      Paint()..color = color,
    );
  }
}
