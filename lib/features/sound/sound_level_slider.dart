import 'package:flutter/material.dart';

import '../../core/speed_pitch/value_slider.dart';
import '../../core/theme/app_theme.dart';
import 'sound_styles.dart';

/// The Sound page's slider (S.css `.snd-sl`): a name and value line over a [ValueSlider] in the
/// output's colour. 90 dp high at normal text size.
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

  /// Where the fill starts (0 dB). Null for Width, which fills from its start.
  final double? zeroValue;
  final List<double> marks;
  final String Function(double mark) markLabel;

  /// What the screen reader says for a value.
  final String Function(double value) semanticValue;
  final ValueChanged<double> onChanged;

  /// A control between the name and the value (Preamp's Auto).
  final Widget? extra;

  /// Extra space at the end side (Width inside the point card: 4).
  final double endPadding;

  static const double _topPadding = 8;
  static const double _bottomPadding = 2;
  static const double _valueMinWidth = 64;
  static const double _nameGap = 8;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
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
          ValueSlider(
            label: name,
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: divisions,
            normalValue: zeroValue,
            marks: marks,
            markLabel: markLabel,
            valueText: semanticValue,
            ink: SoundAccentScope.of(context),
            surface: colors.surfaceContainer,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
