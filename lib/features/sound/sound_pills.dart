import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import 'sound_format.dart';
import 'sound_page_state.dart';
import 'sound_styles.dart';

/// Simple / Advanced (S.css `.snd-seg`): a 48-high pill with a 1 dp outline and 4 dp inside,
/// and a `secondaryContainer` thumb that springs between the halves.
class SoundViewSwitch extends StatelessWidget {
  const SoundViewSwitch({super.key, required this.view, required this.onChanged});

  final SoundView view;
  final ValueChanged<SoundView> onChanged;

  static const double _inset = 4;
  static const Duration _labelFade = Duration(milliseconds: 200);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isReduced = AppMotion.isReduced(context);
    Widget half(SoundView value, String label) {
      final isSelected = value == view;
      return Expanded(
        child: Semantics(
          inMutuallyExclusiveGroup: true,
          selected: isSelected,
          button: true,
          child: InkWell(
            borderRadius: AppRadii.pillRadius,
            onTap: () => onChanged(value),
            child: Center(
              child: AnimatedDefaultTextStyle(
                duration: isReduced ? Duration.zero : _labelFade,
                style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                  color: isSelected ? colors.onSecondaryContainer : colors.onSurfaceVariant,
                  fontWeight: isSelected ? AppFontWeights.semiBoldPlus : FontWeight.w500,
                ),
                child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
          ),
        ),
      );
    }

    return Semantics(
      label: l10n.soundViewLabel,
      container: true,
      child: Container(
        height: SoundSizes.viewSwitchHeight,
        padding: const EdgeInsets.all(_inset),
        decoration: BoxDecoration(
          borderRadius: AppRadii.pillRadius,
          border: Border.all(color: colors.outline, width: SoundSizes.outlineWidth),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Stack(
            children: [
              AnimatedAlign(
                alignment: view == SoundView.simple
                    ? AlignmentDirectional.centerStart
                    : AlignmentDirectional.centerEnd,
                duration: isReduced ? Duration.zero : AppMotion.bouncy.settleDuration,
                curve: AppMotion.bouncy.curve,
                child: FractionallySizedBox(
                  widthFactor: 0.5,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.secondaryContainer,
                      borderRadius: AppRadii.pillRadius,
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  half(SoundView.simple, l10n.soundViewSimple),
                  half(SoundView.advanced, l10n.soundViewAdvanced),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A design chip (A.css `.chip`, S.css `.snd-presets .chip`): 36 high, radius 8, 1 dp outline,
/// 14 px weight 400. Picked: `secondaryContainer` fill and a check that grows in.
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

  static const double _side = 14;
  static const double _pickedStart = 10;
  static const double _icon = 18;
  static const double _iconGap = 6;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isReduced = AppMotion.isReduced(context);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      selected: isSelected,
      button: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: isSelected ? 1 : 0),
        duration: isReduced ? Duration.zero : AppMotion.standard.settleDuration,
        curve: AppMotion.standard.curve,
        builder: (context, picked, _) {
          final shown = picked.clamp(0.0, 1.0);
          final foreground = Color.lerp(colors.onSurface, colors.onSecondaryContainer, shown)!;
          return _ChipFrame(
            height: SoundSizes.presetChipHeight,
            fill: colors.secondaryContainer.withValues(alpha: shown),
            outline: colors.outline.withValues(alpha: 1 - shown),
            onTap: onTap,
            padding: EdgeInsetsDirectional.only(
              start: _side - (_side - _pickedStart) * shown,
              end: _side,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Unpicked chips have no blank tick space (as the app's other filter chips).
                ClipRect(
                  child: SizedBox(
                    width: (_icon + _iconGap) * shown,
                    child: Opacity(
                      opacity: shown,
                      child: Icon(AppIcons.check, size: _icon, color: foreground),
                    ),
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium!.copyWith(color: foreground, fontWeight: FontWeight.w400),
                ),
              ],
            ),
          );
        },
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

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final foreground = isOn ? colors.onSecondaryContainer : colors.onSurface;
    return Semantics(
      toggled: isOn,
      button: true,
      child: _ChipFrame(
        height: SoundSizes.smallToggleHeight,
        fill: isOn ? colors.secondaryContainer : Colors.transparent,
        outline: isOn ? Colors.transparent : colors.outline,
        onTap: onTap,
        padding: const EdgeInsetsDirectional.only(start: 8, end: 12),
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
      child: SizedBox(
        height: height,
        child: Padding(
          padding: padding,
          child: Center(widthFactor: 1, child: child),
        ),
      ),
    ),
  );
}

/// Target Quiet / Normal / Loud (A.css `.seg`, S.css `.snd-tseg`): three equal 44-high
/// buttons in a 1 dp outlined pill, 13 px. The name sits over the number (at .75 opacity),
/// shrunk to fit if needed: on one line the number was cut off at large text (R1-C04).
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

  static const double _sidePadding = 6;
  static const double _numberOpacity = 0.75;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final format = SoundFormat(l10n);
    final outline = BorderSide(color: colors.outline, width: SoundSizes.outlineWidth);
    return Semantics(
      label: l10n.soundTargetLabel,
      container: true,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: AppRadii.pillRadius,
          border: Border.fromBorderSide(outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          type: MaterialType.transparency,
          child: Row(
            children: [
              for (final (index, target) in targets.indexed)
                Expanded(
                  child: Semantics(
                    inMutuallyExclusiveGroup: true,
                    selected: target == selected,
                    button: true,
                    child: _targetButton(
                      context,
                      name: format.targetName(index),
                      number: format.signed(target, isWhole: true),
                      isSelected: target == selected,
                      hasDivider: index > 0,
                      divider: outline,
                      onTap: () => onChanged(target),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _targetButton(
    BuildContext context, {
    required String name,
    required String number,
    required bool isSelected,
    required bool hasDivider,
    required BorderSide divider,
    required VoidCallback onTap,
  }) {
    final colors = context.colors;
    final foreground = isSelected ? colors.onSecondaryContainer : colors.onSurface;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isSelected ? colors.secondaryContainer : null,
        border: hasDivider ? BorderDirectional(start: divider) : null,
      ),
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: SoundSizes.targetButtonHeight,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: _sidePadding),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: '$name\n'),
                      TextSpan(
                        text: number,
                        style: TextStyle(color: foreground.withValues(alpha: _numberOpacity)),
                      ),
                    ],
                  ),
                  maxLines: 2,
                  softWrap: false,
                  textAlign: TextAlign.center,
                  style: SoundText.small13(context).copyWith(
                    color: foreground,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
