import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'sound_styles.dart';

/// The Sound page's slider (S.css `.snd-sl`): a name and value line, a 48-high slider area with
/// a 16-high track filled from the zero value in the output's colour, a 4 × 40 bar thumb, and
/// muted end marks (11 / 14) pulled 6 up under the track. 86 dp high at normal text size.
///
/// Speed and pitch use the core ValueSlider (4 × 44 thumb, 2 gap, emphasised normal mark),
/// which is a different design.
class SoundSlider extends StatelessWidget {
  const SoundSlider({
    super.key,
    required this.name,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.zeroValue,
    required this.marks,
    required this.markLabel,
    required this.semanticValue,
    required this.onChanged,
    this.showZeroDot = true,
    this.extra,
    this.endPadding = 0,
  });

  /// "Bass"; also the screen reader's name.
  final String name;

  /// "+2.5 dB", shown at the end of the name line.
  final String valueText;
  final double value;
  final double min;
  final double max;
  final int divisions;

  /// Where the fill starts (0 dB; the wide end for Width).
  final double zeroValue;
  final List<double> marks;
  final String Function(double mark) markLabel;

  /// What the screen reader says for a value.
  final String Function(double value) semanticValue;
  final ValueChanged<double> onChanged;

  /// The small dot on the zero value (not on Width).
  final bool showZeroDot;

  /// A control between the name and the value (Preamp's Auto).
  final Widget? extra;

  /// Extra space at the end side (Width inside the point card: 4).
  final double endPadding;

  static const double _topPadding = 8;
  static const double _bottomPadding = 2;
  static const double _sliderArea = 48;
  static const double _trackHeight = 16;
  static const double _marksOverlap = 6;
  static const double _valueMinWidth = 64;
  static const double _nameGap = 8;

  double _fraction(double v) => (v - min) / (max - min);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final accent = SoundAccentScope.of(context);
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final markStyle = SoundText.sliderEnds(context).copyWith(color: colors.onSurfaceVariant);
    final marksHeight =
        MediaQuery.textScalerOf(context).scale(markStyle.fontSize!) * markStyle.height!;
    return Padding(
      padding: EdgeInsetsDirectional.only(
        top: _topPadding,
        bottom: _bottomPadding,
        end: endPadding,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: colors.onSurface),
                ),
              ),
              if (extra != null) ...[extra!, const SizedBox(width: _nameGap)],
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: _valueMinWidth),
                child: Text(
                  valueText,
                  textAlign: TextAlign.end,
                  style: SoundText.sliderValue(context).copyWith(color: colors.primary),
                ),
              ),
            ],
          ),
          SizedBox(
            height: _sliderArea - _marksOverlap + marksHeight,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: _sliderArea,
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: _trackHeight,
                      trackShape: _ZeroFillTrackShape(
                        zeroFraction: _fraction(zeroValue),
                        fillColor: accent,
                        trackColor: colors.surfaceContainerHigh,
                        zeroDotColor: showZeroDot ? colors.onSurface.withValues(alpha: 0.5) : null,
                      ),
                      thumbShape: _BarThumbShape(color: accent, ringColor: colors.surfaceContainer),
                      overlayShape: SliderComponentShape.noOverlay,
                      tickMarkShape: SliderTickMarkShape.noTickMark,
                      showValueIndicator: ShowValueIndicator.never,
                    ),
                    child: Semantics(
                      label: name,
                      child: Slider(
                        value: value.clamp(min, max),
                        min: min,
                        max: max,
                        divisions: divisions,
                        padding: EdgeInsets.zero,
                        semanticFormatterCallback: semanticValue,
                        onChanged: onChanged,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: _sliderArea - _marksOverlap,
                  height: marksHeight,
                  child: ExcludeSemantics(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        const inset = _BarThumbShape.width / 2;
                        final width = constraints.maxWidth - 2 * inset;
                        return Stack(
                          clipBehavior: Clip.none,
                          children: [
                            for (final mark in marks)
                              _MarkLabel(
                                x: inset + width * (isRtl ? 1 - _fraction(mark) : _fraction(mark)),
                                // The end labels stay inside the slider.
                                anchor: mark == min
                                    ? (isRtl ? 1.0 : 0.0)
                                    : mark == max
                                    ? (isRtl ? 0.0 : 1.0)
                                    : 0.5,
                                text: markLabel(mark),
                                style: markStyle,
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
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

/// A 16-high track in `surfaceContainerHigh`, filled from the zero value to the thumb in either
/// direction (square fill ends inside the rounded track, as the design's gradient), with a
/// 4 dp dot on the zero value.
class _ZeroFillTrackShape extends SliderTrackShape with BaseSliderTrackShape {
  const _ZeroFillTrackShape({
    required this.zeroFraction,
    required this.fillColor,
    required this.trackColor,
    required this.zeroDotColor,
  });

  final double zeroFraction;
  final Color fillColor;
  final Color trackColor;
  final Color? zeroDotColor;

  static const Radius _trackRadius = Radius.circular(8);
  static const double _zeroDotRadius = 2;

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
    final rounded = RRect.fromRectAndRadius(track, _trackRadius);
    canvas.drawRRect(rounded, Paint()..color = trackColor);
    final zeroX = textDirection == TextDirection.ltr
        ? track.left + zeroFraction * track.width
        : track.right - zeroFraction * track.width;
    canvas
      ..save()
      ..clipRRect(rounded)
      ..drawRect(
        Rect.fromLTRB(
          math.min(zeroX, thumbCenter.dx),
          track.top,
          math.max(zeroX, thumbCenter.dx),
          track.bottom,
        ),
        Paint()..color = fillColor,
      )
      ..restore();
    final dotColor = zeroDotColor;
    if (dotColor != null) {
      canvas.drawCircle(Offset(zeroX, track.center.dy), _zeroDotRadius, Paint()..color = dotColor);
    }
  }
}

/// A 4 × 40 bar (6 wide while dragged) with a 4 dp ring in the card's colour (S.css
/// `::-webkit-slider-thumb`).
class _BarThumbShape extends SliderComponentShape {
  const _BarThumbShape({required this.color, required this.ringColor});

  static const double width = 4;
  static const double _height = 40;
  static const double _draggedExtraWidth = 2;
  static const double _ring = 4;
  static const Radius _radius = Radius.circular(4);

  final Color color;
  final Color ringColor;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size(width, _height);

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
    final bar = Rect.fromCenter(center: center, width: barWidth, height: _height);
    context.canvas
      ..drawRRect(
        RRect.fromRectAndRadius(bar.inflate(_ring), _radius + const Radius.circular(_ring)),
        Paint()..color = ringColor,
      )
      ..drawRRect(RRect.fromRectAndRadius(bar, _radius), Paint()..color = color);
  }
}
