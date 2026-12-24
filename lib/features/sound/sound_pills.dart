import 'package:flutter/material.dart';

import 'package:music_player/core/glass/glass.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/words_and_button.dart';
import 'sound_format.dart';
import 'sound_page_state.dart';
import 'sound_styles.dart';

/// Simple / Advanced above the equalizer.
class SoundViewSwitch extends StatelessWidget {
  const SoundViewSwitch({super.key, required this.view, required this.onChanged});

  final SoundView view;
  final ValueChanged<SoundView> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return GlassChoice<SoundView>(
      semanticLabel: l10n.soundViewLabel,
      options: [
        (SoundView.simple, l10n.soundViewSimple),
        (SoundView.advanced, l10n.soundViewAdvanced),
      ],
      picked: view,
      onPicked: onChanged,
    );
  }
}

/// A preset chip (S.css `.snd-presets .chip`): 36 high, radius 8, 14 px weight 400, 12 at the
/// sides. Only the fill marks the picked one, so a pick never moves the other chips.
class SoundPresetChip extends StatelessWidget {
  const SoundPresetChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  static const double _side = 12;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: isSelected,
      button: true,
      child: _ChipFrame(
        height: SoundSizes.presetChipHeight,
        fill: isSelected ? colors.secondaryContainer : Colors.transparent,
        outline: isSelected ? Colors.transparent : colors.outline,
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: _side),
        child: Text(
          label,
          maxLines: 1,
          style: Theme.of(context).textTheme.bodyMedium!.copyWith(
            color: isSelected ? colors.onSecondaryContainer : colors.onSurface,
            fontWeight: FontWeight.w400,
          ),
        ),
      ),
    );
  }
}

/// Preamp's Auto (S.css `.snd-auto`): 32 high, radius 8, 1 dp outline, 13 px, a check when on
/// and a tune icon when off.
class SoundAutoToggle extends StatelessWidget {
  const SoundAutoToggle({super.key, required this.label, required this.isOn, required this.onTap});

  final String label;
  final bool isOn;
  final VoidCallback onTap;

  static const double _icon = 18;
  static const double _iconGap = 4;
  static const EdgeInsetsDirectional _padding = EdgeInsetsDirectional.only(start: 8, end: 12);

  double widthIn(BuildContext context) =>
      _padding.horizontal +
      _icon +
      _iconGap +
      textWidthIn(context, label, SoundText.small13(context));

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final foreground = isOn ? colors.onSecondaryContainer : colors.onSurface;
    return Semantics(
      enabled: true,
      toggled: isOn,
      button: true,
      child: _ChipFrame(
        height: SoundSizes.smallToggleHeight,
        fill: isOn ? colors.secondaryContainer : Colors.transparent,
        outline: isOn ? Colors.transparent : colors.outline,
        onTap: onTap,
        padding: _padding,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(isOn ? AppIcons.check : AppIcons.tune, size: _icon, color: foreground),
            const SizedBox(width: _iconGap),
            Text(label, maxLines: 1, style: SoundText.small13(context).copyWith(color: foreground)),
          ],
        ),
      ),
    );
  }
}

class _ChipFrame extends StatelessWidget {
  const _ChipFrame({
    required this.height,
    required this.fill,
    required this.outline,
    required this.onTap,
    required this.padding,
    required this.child,
  });

  final double height;
  final Color fill;
  final Color outline;
  final VoidCallback onTap;
  final EdgeInsetsGeometry padding;
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: fill,
    shape: RoundedRectangleBorder(
      borderRadius: AppRadii.chipRadius,
      side: BorderSide(color: outline, width: SoundSizes.outlineWidth),
    ),
    child: InkWell(
      borderRadius: AppRadii.chipRadius,
      onTap: onTap,
      // Large text makes it higher.
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: height),
        child: Padding(
          padding: padding,
          child: Center(widthFactor: 1, heightFactor: 1, child: child),
        ),
      ),
    ),
  );
}

/// Loudness target: Quiet / Normal / Loud, each with its number.
class SoundTargetButtons extends StatelessWidget {
  const SoundTargetButtons({
    super.key,
    required this.targets,
    required this.selected,
    required this.onChanged,
  });

  final List<double> targets;
  final double selected;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final format = SoundFormat(l10n);
    return GlassChoice<double>(
      semanticLabel: l10n.soundTargetLabel,
      options: [for (final (index, target) in targets.indexed) (target, format.targetName(index))],
      detailOf: (target) => format.signed(target, isWhole: true),
      picked: selected,
      onPicked: onChanged,
    );
  }
}
