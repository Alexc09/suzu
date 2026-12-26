import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/whole_words.dart';
import '../../core/widgets/words_and_button.dart';
import 'sound_pills.dart';
import 'sound_styles.dart';

/// The line over a slider: its name, Preamp's Auto and the value. Where a word of the name does not
/// fit beside the others (large text, a long translation), the name gets a line of its own. The
/// screen reader hears name and value from the slider, so of this line it has only Auto.
class SliderNameLine extends StatelessWidget {
  const SliderNameLine({
    super.key,
    required this.name,
    required this.valueText,
    required this.endValueTexts,
    this.auto,
  });

  final String name;
  final String valueText;

  /// The values at both ends of the slider. The line is laid out for the widest, so nothing jumps
  /// while the finger slides.
  final List<String> endValueTexts;
  final SoundAutoToggle? auto;

  static const double _valueMinWidth = 64;
  static const double _gap = 8;
  static final RegExp _space = RegExp(r'\s+');

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final nameStyle = Theme.of(context).textTheme.bodyLarge!.copyWith(color: colors.onSurface);
    final valueStyle = SoundText.sliderValue(context).copyWith(color: colors.primary);
    double widest(Iterable<String> texts, TextStyle style) =>
        texts.map((text) => textWidthIn(context, text, style)).fold(0, math.max);
    final value = ConstrainedBox(
      constraints: const BoxConstraints(minWidth: _valueMinWidth),
      child: ExcludeSemantics(
        child: Text(valueText, textAlign: TextAlign.end, style: valueStyle),
      ),
    );
    final nameText = ExcludeSemantics(child: Text(name, style: nameStyle));
    final auto = this.auto;
    final others =
        (auto == null ? 0 : auto.widthIn(context) + _gap) +
        math.max(_valueMinWidth, widest([valueText, ...endValueTexts], valueStyle));
    final longestWord = widest(name.split(_space), nameStyle);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (longestWord + others <= constraints.maxWidth) {
          return Row(
            children: [
              Expanded(child: nameText),
              if (auto != null) ...[auto, const SizedBox(width: _gap)],
              value,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            WholeWords(child: nameText),
            Row(
              children: [
                ?auto,
                const SizedBox(width: _gap),
                Expanded(child: value),
              ],
            ),
          ],
        );
      },
    );
  }
}
