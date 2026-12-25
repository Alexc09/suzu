import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../platform/models.dart';
import 'sound_format.dart';
import 'sound_level_slider.dart';
import 'sound_pills.dart';
import 'sound_styles.dart';

/// The line above the graph: "Response" or "Parametric · 3 of 10 points", and the AutoEq chip.
class CurveSourceLine extends StatelessWidget {
  const CurveSourceLine({
    super.key,
    required this.sound,
    required this.isAdvanced,
    required this.maxPoints,
    required this.autoEqName,
    required this.onRemoveAutoEq,
  });

  final OutputSound sound;
  final bool isAdvanced;
  final int maxPoints;

  /// "AutoEq · Sennheiser HD 600 (oratory1990)", or null without a correction.
  final String? autoEqName;
  final VoidCallback onRemoveAutoEq;

  /// S.css `.snd-src-l`: letter-spacing .02em of 12 px.
  static const double _labelLetterSpacing = 0.24;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final name = autoEqName;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: SoundSizes.sourceLineMinHeight),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          spacing: AppSpacing.sm,
          runSpacing: 6,
          children: [
            Text(
              isAdvanced
                  ? l10n.soundSourceParametric(sound.points.length, maxPoints)
                  : l10n.soundSourceResponse,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
                fontWeight: FontWeight.w600,
                letterSpacing: _labelLetterSpacing,
              ),
            ),
            if (name != null) _AutoEqSourceChip(name: name, onRemove: onRemoveAutoEq),
          ],
        ),
      ),
    );
  }
}

/// The AutoEq chip above the curve (S.css `.snd-src-a`): 32 high, radius 8, 6 between its
/// parts, with a 28-high Remove (radius 6, 10 at the sides, 650 12 px).
class _AutoEqSourceChip extends StatelessWidget {
  const _AutoEqSourceChip({required this.name, required this.onRemove});

  final String name;
  final VoidCallback onRemove;

  static const double _gap = 6;
  static const double _icon = 16;
  static const BorderRadius _removeRadius = BorderRadius.all(Radius.circular(6));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textStyle = SoundText.chip12(context);
    return Container(
      height: SoundSizes.sourceChipHeight,
      padding: const EdgeInsetsDirectional.only(start: 10, end: 2),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: AppRadii.chipRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(AppIcons.headphones, size: _icon, color: colors.onSecondaryContainer),
          const SizedBox(width: _gap),
          Flexible(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textStyle.copyWith(
                color: colors.onSecondaryContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: _gap),
          Semantics(
            button: true,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: _removeRadius,
                onTap: onRemove,
                child: Container(
                  height: SoundSizes.sourceRemoveHeight,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  alignment: Alignment.center,
                  child: Text(
                    l10n.soundAutoEqRemove,
                    style: textStyle.copyWith(
                      color: SoundAccent.removeColor(colors, context.appColors.hue),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A rounded card on `surfaceContainer` (design `snd-card`).
class SoundCard extends StatelessWidget {
  const SoundCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding ?? const EdgeInsets.fromLTRB(20, 8, 20, 12),
    decoration: BoxDecoration(
      color: context.colors.surfaceContainer,
      borderRadius: SoundSizes.largeRadius,
    ),
    child: child,
  );
}

/// A level slider in dB: −12 … +12 with 0 in the middle (spec §2 "EQ slider").
class EqLevelSlider extends StatelessWidget {
  const EqLevelSlider({
    super.key,
    required this.name,
    required this.value,
    required this.min,
    required this.max,
    required this.step,
    required this.onChanged,
    this.auto,
  });

  final String name;
  final double value;
  final double min;
  final double max;
  final double step;
  final ValueChanged<double> onChanged;
  final SoundAutoToggle? auto;

  @override
  Widget build(BuildContext context) {
    final format = SoundFormat(AppLocalizations.of(context));
    return SoundSlider(
      name: name,
      valueText: format.db(value),
      value: value,
      min: min,
      max: max,
      divisions: ((max - min) / step).round(),
      zeroValue: 0,
      marks: [min, 0, max],
      markLabel: (mark) => format.signed(mark, isWhole: true),
      semanticValue: format.db,
      onChanged: onChanged,
      auto: auto,
    );
  }
}
