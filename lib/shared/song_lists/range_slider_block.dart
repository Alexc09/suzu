import 'package:flutter/material.dart';

import '../../core/glass/glass.dart';
import '../../core/theme/app_theme.dart';
import 'filter_parts.dart';

/// A range picked with a slider with two ends: the range in words, the slider, and what its ends
/// stand for. "Tempo" in Filter songs and the smart playlist rule "Length".
class RangeSliderBlock extends StatelessWidget {
  const RangeSliderBlock({
    super.key,
    required this.words,
    required this.lowEnd,
    required this.highEnd,
    required this.slider,
    this.trailing,
  });

  /// "100 to 130 BPM".
  final String words;

  /// Beside [words].
  final Widget? trailing;
  final String lowEnd;
  final String highEnd;

  /// Null: there is no range to pick from, so [words] stand alone.
  final GlassRangeSlider? slider;

  static const double _lineMinHeight = 32;

  /// Design `.flt-ends { margin: -6px 0 10px }` under a 44 high slider. Ours is 48 high, so the
  /// words go 2 further up to lie as close to its line.
  static const double _endsUp = 8;
  static const double _endsBottom = 10 - _endsUp;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final endStyle = textTheme.bodySmall?.copyWith(color: context.colors.onSurfaceVariant);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _lineMinHeight),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  words,
                  style: textTheme.bodyLarge?.copyWith(
                    fontSize: FilterSizes.lineTextSize,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
        ),
        if (slider case final slider?) ...[
          slider,
          Padding(
            padding: const EdgeInsets.only(bottom: _endsBottom),
            child: Transform.translate(
              offset: const Offset(0, -_endsUp),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(lowEnd, style: endStyle),
                  Text(highEnd, style: endStyle),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
