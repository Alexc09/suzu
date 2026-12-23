import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/speed_pitch/speed_pitch_format.dart';
import '../../core/speed_pitch/value_slider.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/settings_group.dart';
import '../../data/config/tuning.dart';
import '../../data/providers.dart';

/// The block of Speed and pitch (design spec §4.15): the Speed slider, the switch "Pitch follows
/// speed" and the Pitch slider, each slider with its value and Reset. The player's Speed and pitch
/// sheet and EQ & FX show the same block (user, 2026-12-21: "Use the sliders"); each says what its
/// values are and what a change does.
class SpeedPitchBlock extends ConsumerWidget {
  const SpeedPitchBlock({
    super.key,
    required this.speed,
    required this.isSpeedChanged,
    required this.pitchHeard,
    required this.isPitchChanged,
    required this.pitchFollowsSpeed,
    required this.onSpeedChanged,
    required this.onPitchChanged,
    required this.onChangeEnd,
    required this.onResetSpeed,
    required this.onResetPitch,
    required this.onPitchFollowsSpeedChanged,
    this.pitchFollowsSpeedHint,
    this.margin = EdgeInsets.zero,
  });

  final double speed;

  /// The value in primary and Reset on.
  final bool isSpeedChanged;

  /// The pitch heard, also while it follows the speed ("+3.9 st").
  final double pitchHeard;
  final bool isPitchChanged;

  /// Pitch can't move then, and its Reset is off.
  final bool pitchFollowsSpeed;
  final ValueChanged<double> onSpeedChanged;
  final ValueChanged<double> onPitchChanged;
  final VoidCallback onChangeEnd;
  final VoidCallback onResetSpeed;
  final VoidCallback onResetPitch;

  /// Null: the switch row is greyed and does nothing ([pitchFollowsSpeedHint] says why).
  final ValueChanged<bool>? onPitchFollowsSpeedChanged;

  /// The line under "Pitch follows speed"; null uses the usual one.
  final String? pitchFollowsSpeedHint;
  final EdgeInsets margin;

  /// Design: a switch row that does nothing yet is greyed to 55%.
  static const double _offRowOpacity = 0.55;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final format = SpeedPitchFormat(l10n);
    final tuning = ref.watch(tuningProvider).speedPitch;
    final cardColor = colors.surface;
    // Beyond the ends (below 0.71× or above 1.41× with Pitch follows speed, also after it was switched
    // off) the thumb stays at the end and the number says the real value.
    final sliderPitch = pitchHeard.clamp(
      tuning.minPitchSemitones.toDouble(),
      tuning.maxPitchSemitones.toDouble(),
    );
    final onFollows = onPitchFollowsSpeedChanged;
    final followsRow = SettingsSwitchRow(
      title: l10n.speedPitchFollowsSpeed,
      subtitle: pitchFollowsSpeedHint ?? l10n.speedPitchFollowsSpeedHint,
      // As high with either line, so nothing below moves when a speed is set.
      subtitleRoomFor: [if (pitchFollowsSpeedHint != null) l10n.speedPitchFollowsSpeedHint],
      value: pitchFollowsSpeed,
      onChanged: onFollows ?? (_) {},
    );
    return Container(
      margin: margin,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      decoration: BoxDecoration(color: cardColor, borderRadius: AppRadii.cardRadius),
      child: Column(
        children: [
          SpeedPitchSliderBlock(
            icon: AppIcons.speed,
            name: l10n.speedPitchSpeed,
            valueText: format.speed(speed),
            isChanged: isSpeedChanged,
            resetLabel: l10n.speedPitchResetSpeed,
            onReset: onResetSpeed,
            slider: ValueSlider(
              label: l10n.speedPitchSpeed,
              value: speed,
              min: tuning.minSpeed,
              max: tuning.maxSpeed,
              divisions: ((tuning.maxSpeed - tuning.minSpeed) / tuning.speedStep).round(),
              normalValue: SpeedPitchTuning.normalSpeed,
              marks: tuning.speedMarks,
              markLabel: format.speed,
              valueText: format.speed,
              surface: cardColor,
              onChanged: onSpeedChanged,
              onChangeEnd: (_) => onChangeEnd(),
            ),
          ),
          Divider(height: 1, color: colors.outlineVariant),
          if (onFollows != null)
            followsRow
          else
            Semantics(
              enabled: false,
              child: IgnorePointer(
                child: AnimatedOpacity(
                  opacity: _offRowOpacity,
                  duration: AppMotion.isReduced(context) ? Duration.zero : AppMotion.effectsDim,
                  child: followsRow,
                ),
              ),
            ),
          Divider(height: 1, color: colors.outlineVariant),
          SpeedPitchSliderBlock(
            icon: AppIcons.graphicEq,
            name: l10n.speedPitchPitch,
            valueText: format.pitch(pitchHeard),
            isChanged: isPitchChanged,
            isEnabled: !pitchFollowsSpeed,
            resetLabel: l10n.speedPitchResetPitch,
            onReset: onResetPitch,
            slider: ValueSlider(
              label: l10n.speedPitchPitch,
              value: sliderPitch,
              min: tuning.minPitchSemitones.toDouble(),
              max: tuning.maxPitchSemitones.toDouble(),
              divisions: tuning.maxPitchSemitones - tuning.minPitchSemitones,
              normalValue: SpeedPitchTuning.normalPitchSemitones.toDouble(),
              marks: [for (final mark in tuning.pitchMarks) mark.toDouble()],
              markLabel: (mark) => format.signedSemitones(mark.round()),
              // The slider asks for its own value on its nearest step.
              valueText: (pitch) => format.pitch(
                pitchFollowsSpeed || pitch.round() == sliderPitch.round()
                    ? pitchHeard
                    : pitch.round(),
              ),
              surface: cardColor,
              onChanged: pitchFollowsSpeed ? null : onPitchChanged,
              onChangeEnd: (_) => onChangeEnd(),
            ),
          ),
        ],
      ),
    );
  }
}

/// One slider with its icon, name, value (in `primary` when [isChanged]) and Reset button. Not
/// [isEnabled] (the pitch while it follows the speed): the value in grey, Reset off, the slider at
/// half strength.
class SpeedPitchSliderBlock extends StatelessWidget {
  const SpeedPitchSliderBlock({
    super.key,
    required this.icon,
    required this.name,
    required this.valueText,
    required this.isChanged,
    this.isEnabled = true,
    required this.resetLabel,
    required this.onReset,
    required this.slider,
  });

  final IconData icon;
  final String name;
  final String valueText;
  final bool isChanged;
  final bool isEnabled;
  final String resetLabel;
  final VoidCallback onReset;
  final Widget slider;

  /// Design `.spp-block.off input { opacity: .5 }`.
  static const double _disabledSliderOpacity = 0.5;

  /// The width, at 100% text, under which the top line has no room for Reset.
  static const double _oneLineMinWidth = 180;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final canReset = isEnabled && isChanged;
    final reset = Semantics(
      button: true,
      enabled: canReset,
      label: resetLabel,
      onTap: canReset ? onReset : null,
      excludeSemantics: true,
      child: PillButton(
        label: l10n.speedPitchReset,
        icon: AppIcons.restartAlt,
        style: PillButtonStyle.outline,
        isSmall: true,
        onPressed: canReset ? onReset : null,
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // With large text on a narrow screen Reset goes under the value, so nothing is cut.
          LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow =
                  constraints.maxWidth / MediaQuery.textScalerOf(context).scale(1) <
                  _oneLineMinWidth;
              final head = Row(
                children: [
                  Icon(icon, color: colors.onSurfaceVariant),
                  const SizedBox(width: AppSpacing.md),
                  Text(name, style: textTheme.bodyLarge?.copyWith(color: colors.onSurface)),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(end: AppSpacing.xs),
                      child: Text(
                        valueText,
                        textAlign: TextAlign.end,
                        // `.spp-v`: Figtree 700 20px, line height 1.
                        style: textTheme.titleLarge?.copyWith(
                          height: 1,
                          color: canReset ? colors.primary : colors.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                  if (!isNarrow) reset,
                ],
              );
              if (!isNarrow) return head;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: AppSpacing.xs,
                children: [head, reset],
              );
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          if (isEnabled) slider else Opacity(opacity: _disabledSliderOpacity, child: slider),
        ],
      ),
    );
  }
}
