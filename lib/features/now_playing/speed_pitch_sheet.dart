import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/speed_pitch/speed_pitch_format.dart';
import '../../core/speed_pitch/value_slider.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/settings_group.dart';
import '../../data/config/tuning.dart';
import '../../data/playback/speed_pitch_controller.dart';
import '../../data/providers.dart';

/// Opens Speed and pitch (spec §4.15). From Now playing's ⋮ menu and speed badge, the
/// chords' chips, and (through the app) the mini player's badge.
Future<void> showSpeedPitchSheet(BuildContext context) =>
    showAppBottomSheet<void>(context: context, builder: (_) => const SpeedPitchSheet());

/// Two sliders, Speed (0.5–2×) and Pitch (−6 to +6 semitones), each with a Reset button, and
/// between them the switch "Pitch follows speed". Changes play at once; the value is saved when a
/// drag ends.
class SpeedPitchSheet extends ConsumerWidget {
  const SpeedPitchSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final format = SpeedPitchFormat(l10n);
    final tuning = ref.watch(tuningProvider).speedPitch;
    final value = ref.watch(speedPitchProvider);
    final controller = ref.read(speedPitchProvider.notifier);
    final cardColor = colors.surface;
    return BottomSheetFrame(
      title: l10n.speedPitchTitle,
      subtitle: l10n.speedPitchSubtitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(
              AppSpacing.listSide,
              AppSpacing.xs,
              AppSpacing.listSide,
              0,
            ),
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            decoration: BoxDecoration(color: cardColor, borderRadius: AppRadii.cardRadius),
            child: Column(
              children: [
                _SliderBlock(
                  icon: AppIcons.speed,
                  name: l10n.speedPitchSpeed,
                  valueText: format.speed(value.speed),
                  isNormal: value.isSpeedNormal,
                  resetLabel: l10n.speedPitchResetSpeed,
                  onReset: controller.resetSpeed,
                  slider: ValueSlider(
                    label: l10n.speedPitchSpeed,
                    value: value.speed,
                    min: tuning.minSpeed,
                    max: tuning.maxSpeed,
                    divisions: ((tuning.maxSpeed - tuning.minSpeed) / tuning.speedStep).round(),
                    normalValue: SpeedPitchTuning.normalSpeed,
                    marks: tuning.speedMarks,
                    markLabel: format.speed,
                    valueText: format.speed,
                    surface: cardColor,
                    onChanged: (speed) => controller.setSpeed(speed, save: false),
                    onChangeEnd: controller.setSpeed,
                  ),
                ),
                Divider(height: 1, color: colors.outlineVariant),
                SettingsSwitchRow(
                  title: l10n.speedPitchFollowsSpeed,
                  subtitle: l10n.speedPitchFollowsSpeedHint,
                  value: value.pitchFollowsSpeed,
                  onChanged: (isOn) => controller.setPitchFollowsSpeed(isOn: isOn),
                ),
                Divider(height: 1, color: colors.outlineVariant),
                _SliderBlock(
                  icon: AppIcons.graphicEq,
                  name: l10n.speedPitchPitch,
                  valueText: format.pitch(value.pitchHeard),
                  isNormal: value.isPitchNormal,
                  isEnabled: !value.pitchFollowsSpeed,
                  resetLabel: l10n.speedPitchResetPitch,
                  onReset: controller.resetPitch,
                  slider: ValueSlider(
                    label: l10n.speedPitchPitch,
                    // Beyond the ends (below 0.71× or above 1.41×) the thumb stays at the end and
                    // the number says the real value.
                    value: value.pitchHeard.clamp(
                      tuning.minPitchSemitones.toDouble(),
                      tuning.maxPitchSemitones.toDouble(),
                    ),
                    min: tuning.minPitchSemitones.toDouble(),
                    max: tuning.maxPitchSemitones.toDouble(),
                    divisions: tuning.maxPitchSemitones - tuning.minPitchSemitones,
                    normalValue: SpeedPitchTuning.normalPitchSemitones.toDouble(),
                    marks: [for (final mark in tuning.pitchMarks) mark.toDouble()],
                    markLabel: (mark) => format.signedSemitones(mark.round()),
                    valueText: (pitch) => value.pitchFollowsSpeed
                        ? format.pitch(value.pitchHeard)
                        : format.pitch(pitch.round()),
                    surface: cardColor,
                    onChanged: value.pitchFollowsSpeed
                        ? null
                        : (pitch) => controller.setPitch(pitch.round(), save: false),
                    onChangeEnd: (pitch) => controller.setPitch(pitch.round()),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            // `.why { margin: 12px 24px 4px; gap: 10px; align-items: center }`.
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.md,
              AppSpacing.xl,
              AppSpacing.xs,
            ),
            child: Row(
              children: [
                Icon(AppIcons.info, size: 18, color: colors.onSurfaceVariant),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.speedPitchFooter,
                    style: context.appText.note.copyWith(color: colors.onSurfaceVariant),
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

/// One slider with its icon, name, value (in `primary` when changed) and Reset button. Not
/// [isEnabled] (the pitch while it follows the speed): the value in grey, Reset off, the slider at
/// half strength.
class _SliderBlock extends StatelessWidget {
  const _SliderBlock({
    required this.icon,
    required this.name,
    required this.valueText,
    required this.isNormal,
    this.isEnabled = true,
    required this.resetLabel,
    required this.onReset,
    required this.slider,
  });

  final IconData icon;
  final String name;
  final String valueText;
  final bool isNormal;
  final bool isEnabled;
  final String resetLabel;
  final VoidCallback onReset;
  final Widget slider;

  /// Design `.spp-block.off input { opacity: .5 }`.
  static const double _disabledSliderOpacity = 0.5;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    final canReset = isEnabled && !isNormal;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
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
              Semantics(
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
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (isEnabled) slider else Opacity(opacity: _disabledSliderOpacity, child: slider),
        ],
      ),
    );
  }
}
