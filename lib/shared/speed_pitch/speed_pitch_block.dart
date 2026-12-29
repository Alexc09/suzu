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
import '../../core/widgets/whole_words.dart';
import '../../core/widgets/words_and_button.dart' show textWidthIn;
import '../../data/config/tuning.dart';
import '../../data/playback/speed_pitch.dart';
import '../../data/providers.dart';

/// The block of Speed and pitch (design spec §4.15): the Speed slider, the switch "Pitch follows
/// speed" and the Pitch slider with − and + for one step, each slider with its value and Reset. The player's Speed and pitch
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
    double stepOf(double pitch) => SpeedPitch.steppedPitch(pitch, tuning);
    // One step of the slider is about 2 dp, too little for a finger. As a drag of one step.
    Widget stepButton(IconData icon, String label, {required double by, required bool hasRoom}) =>
        IconButton(
          tooltip: label,
          icon: Icon(icon),
          // The whole row is at half strength then.
          disabledColor: pitchFollowsSpeed ? colors.onSurfaceVariant : null,
          onPressed: pitchFollowsSpeed || !hasRoom
              ? null
              : () {
                  onPitchChanged(stepOf(pitchHeard + by));
                  onChangeEnd();
                },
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
            widestValueText: format.speed(tuning.minSpeed + tuning.speedStep),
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
            widestValueText: format.pitch(tuning.minPitchSemitones - 0.1),
            isChanged: isPitchChanged,
            isEnabled: !pitchFollowsSpeed,
            resetLabel: l10n.speedPitchResetPitch,
            onReset: onResetPitch,
            slider: Row(
              // The buttons beside the line, not beside the line with its words.
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                stepButton(
                  AppIcons.remove,
                  l10n.speedPitchPitchDown,
                  by: -tuning.pitchStep,
                  hasRoom: pitchHeard > tuning.minPitchSemitones,
                ),
                Expanded(
                  child: ValueSlider(
                    label: l10n.speedPitchPitch,
                    value: sliderPitch,
                    min: tuning.minPitchSemitones.toDouble(),
                    max: tuning.maxPitchSemitones.toDouble(),
                    divisions:
                        ((tuning.maxPitchSemitones - tuning.minPitchSemitones) / tuning.pitchStep)
                            .round(),
                    normalValue: SpeedPitchTuning.normalPitchSemitones.toDouble(),
                    marks: [for (final mark in tuning.pitchMarks) mark.toDouble()],
                    markLabel: format.signedSemitones,
                    // The slider asks for its own value on its nearest step.
                    valueText: (pitch) => format.pitch(
                      pitchFollowsSpeed || stepOf(pitch) == stepOf(sliderPitch)
                          ? pitchHeard
                          : stepOf(pitch),
                    ),
                    surface: cardColor,
                    onChanged: pitchFollowsSpeed ? null : onPitchChanged,
                    onChangeEnd: (_) => onChangeEnd(),
                  ),
                ),
                stepButton(
                  AppIcons.add,
                  l10n.speedPitchPitchUp,
                  by: tuning.pitchStep,
                  hasRoom: pitchHeard < tuning.maxPitchSemitones,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One slider with its icon, name, value (in `primary` when [isChanged]) and Reset button. Not
/// [isEnabled] (the pitch while it follows the speed): the value in grey, Reset off, the slider at
/// half strength. The screen reader hears name and value from the slider only.
class SpeedPitchSliderBlock extends StatelessWidget {
  const SpeedPitchSliderBlock({
    super.key,
    required this.icon,
    required this.name,
    required this.valueText,
    required this.widestValueText,
    required this.isChanged,
    this.isEnabled = true,
    required this.resetLabel,
    required this.onReset,
    required this.slider,
  });

  final IconData icon;
  final String name;
  final String valueText;

  /// About the widest value the slider can show: the top line is laid out for it, so nothing jumps
  /// while the finger slides.
  final String widestValueText;
  final bool isChanged;
  final bool isEnabled;
  final String resetLabel;
  final VoidCallback onReset;
  final Widget slider;

  /// Design `.spp-block.off input { opacity: .5 }`.
  static const double _disabledSliderOpacity = 0.5;

  /// The width, at 100% text, under which the top line has no room for Reset.
  static const double _oneLineMinWidth = 180;

  static const double _iconSize = 24;

  /// The icon and the side paddings of the small Reset button.
  static const double _resetRoom = 48;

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
              // `.spp-v`: Figtree 700 20px, line height 1.
              final valueStyle = textTheme.titleLarge!.copyWith(
                height: 1,
                color: canReset ? colors.primary : colors.onSurfaceVariant,
                fontFeatures: const [FontFeature.tabularFigures()],
              );
              final nameStyle = textTheme.bodyLarge!.copyWith(color: colors.onSurface);
              final wordsWidth =
                  _iconSize +
                  AppSpacing.md +
                  textWidthIn(context, name, nameStyle) +
                  AppSpacing.xs +
                  textWidthIn(context, widestValueText, valueStyle) +
                  AppSpacing.xs;
              final resetWidth =
                  textWidthIn(context, l10n.speedPitchReset, textTheme.labelLarge!) + _resetRoom;
              final isNarrow =
                  constraints.maxWidth / MediaQuery.textScalerOf(context).scale(1) <
                      _oneLineMinWidth ||
                  wordsWidth + resetWidth > constraints.maxWidth;
              final value = Padding(
                padding: const EdgeInsetsDirectional.only(end: AppSpacing.xs),
                child: ExcludeSemantics(
                  child: Text(valueText, textAlign: TextAlign.end, style: valueStyle),
                ),
              );
              final nameText = ExcludeSemantics(child: Text(name, style: nameStyle));
              final hasValueBelow = wordsWidth > constraints.maxWidth;
              final head = Row(
                children: [
                  Icon(icon, size: _iconSize, color: colors.onSurfaceVariant),
                  const SizedBox(width: AppSpacing.md),
                  if (hasValueBelow)
                    Expanded(child: WholeWords(child: nameText))
                  else ...[
                    nameText,
                    Expanded(child: value),
                  ],
                  if (!isNarrow) reset,
                ],
              );
              if (!isNarrow) return head;
              if (hasValueBelow) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  spacing: AppSpacing.xs,
                  children: [head, value, reset],
                );
              }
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
