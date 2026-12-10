import 'package:flutter/material.dart';

import '../glass/glass.dart';
import '../theme/app_theme.dart';

/// A [GlassSlider] with words under it, for speed, pitch and the Sound page (design `.snd-sl`,
/// `.snd-sl-ends`). Every word stands at its real place on the line; the first and last stay
/// inside the slider. A short line joins the normal value to its word.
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
    required this.surface,
    required this.onChanged,
    this.onChangeEnd,
    this.ink,
  });

  /// The screen reader's name for the slider ("Speed").
  final String label;
  final double value;
  final double min;
  final double max;
  final int divisions;

  /// Where the coloured part starts ("1×", "0 dB"). Null: the slider has no normal value and fills
  /// from the start of the line.
  final double? normalValue;
  final List<double> marks;
  final String Function(double mark) markLabel;

  /// What the screen reader says for a value ("1.25×").
  final String Function(double value) valueText;

  /// The colour of the card the slider lies on.
  final Color surface;

  /// Null: the slider shows [value] and cannot be moved.
  final ValueChanged<double>? onChanged;
  final ValueChanged<double>? onChangeEnd;

  /// The colour of the drop and the filled part. Null uses primary.
  final Color? ink;

  /// The marks reach this far up into the slider's 48 high touch area.
  static const double _markOverlap = 4;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        label: label,
        child: GlassSlider(
          value: value,
          min: min,
          max: max,
          divisions: divisions,
          fillFrom: normalValue,
          ink: ink,
          surface: surface,
          semanticFormatterCallback: valueText,
          onChanged: onChanged,
          onChangeEnd: onChangeEnd,
        ),
      ),
      ExcludeSemantics(
        child: _Marks(
          overlap: _markOverlap,
          normalValue: normalValue,
          marks: [for (final mark in marks) (mark, (mark - min) / (max - min), markLabel(mark))],
        ),
      ),
    ],
  );
}

class _Marks extends StatelessWidget {
  const _Marks({required this.overlap, required this.normalValue, required this.marks});

  final double overlap;
  final double? normalValue;

  /// Each value with its share of the line and its word.
  final List<(double, double, String)> marks;

  /// The drop's centre stops this far from each end.
  static final double _lineInset = GlassSliderValues.drop.width / 2;
  static const double _tickWidth = 1.5;
  static const double _tickHeight = 6;

  /// From the top of the tick to the top of the words.
  static const double _tickAbove = 8;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.onSurfaceVariant;
    final style = context.appText.sliderEnds.copyWith(color: color);
    final height = MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height!;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return SizedBox(
      height: height - overlap,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final line = constraints.maxWidth - 2 * _lineInset;
          double xOf(double share) => _lineInset + line * (isRtl ? 1 - share : share);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              for (final (value, share, word) in marks) ...[
                if (value == normalValue)
                  Positioned(
                    left: xOf(share) - _tickWidth / 2,
                    top: -overlap - _tickAbove,
                    child: Container(
                      width: _tickWidth,
                      height: _tickHeight,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                  ),
                if (share == 0)
                  PositionedDirectional(
                    start: 0,
                    top: -overlap,
                    child: Text(word, maxLines: 1, style: style),
                  )
                else if (share == 1)
                  PositionedDirectional(
                    end: 0,
                    top: -overlap,
                    child: Text(word, maxLines: 1, style: style),
                  )
                else
                  Positioned(
                    left: xOf(share),
                    top: -overlap,
                    child: FractionalTranslation(
                      translation: const Offset(-0.5, 0),
                      child: Text(word, maxLines: 1, style: style),
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}
