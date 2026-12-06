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
import '../../data/config/tuning.dart';
import '../../data/playback/speed_pitch_controller.dart';
import '../../data/providers.dart';

/// Opens Speed and pitch (spec §4.15). From Now playing's Speed button and badge, and (through
/// the app) the mini player's badge.
Future<void> showSpeedPitchSheet(BuildContext context) =>
    showAppBottomSheet<void>(
      context: context,
      builder: (_) => const SpeedPitchSheet(),
    );

/// Two sliders, Speed (0.5–2×) and Pitch (−6 to +6 semitones), each with a Reset button.
/// Changes play at once; the value is saved when a drag ends.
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
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: AppRadii.cardRadius,
            ),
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
                    divisions:
                        ((tuning.maxSpeed - tuning.minSpeed) / tuning.speedStep)
                            .round(),
                    normalValue: SpeedPitchTuning.normalSpeed,
                    marks: tuning.speedMarks,
                    markLabel: format.speed,
                    valueText: format.speed,
                    backgroundColor: cardColor,
                    onChanged: (speed) =>
                        controller.setSpeed(speed, save: false),
                    onChangeEnd: controller.setSpeed,
                  ),
                ),
                Divider(height: 1, color: colors.outlineVariant),
                _SliderBlock(
                  icon: AppIcons.graphicEq,
                  name: l10n.speedPitchPitch,
                  valueText: format.pitch(value.pitchSemitones),
                  isNormal: value.isPitchNormal,
                  resetLabel: l10n.speedPitchResetPitch,
                  onReset: controller.resetPitch,
                  slider: ValueSlider(
                    label: l10n.speedPitchPitch,
                    value: value.pitchSemitones.toDouble(),
                    min: tuning.minPitchSemitones.toDouble(),
                    max: tuning.maxPitchSemitones.toDouble(),
                    divisions:
                        tuning.maxPitchSemitones - tuning.minPitchSemitones,
                    normalValue: SpeedPitchTuning.normalPitchSemitones
                        .toDouble(),
                    marks: [
                      for (final mark in tuning.pitchMarks) mark.toDouble(),
                    ],
                    markLabel: (mark) => format.signedSemitones(mark.round()),
                    valueText: (pitch) => format.pitch(pitch.round()),
                    backgroundColor: cardColor,
                    onChanged: (pitch) =>
                        controller.setPitch(pitch.round(), save: false),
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
                    style: context.appText.note.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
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

/// One slider with its icon, name, value (in `primary` when changed) and Reset button.
class _SliderBlock extends StatelessWidget {
  const _SliderBlock({
    required this.icon,
    required this.name,
    required this.valueText,
    required this.isNormal,
    required this.resetLabel,
    required this.onReset,
    required this.slider,
  });

  final IconData icon;
  final String name;
  final String valueText;
  final bool isNormal;
  final String resetLabel;
  final VoidCallback onReset;
  final Widget slider;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        10,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: colors.onSurfaceVariant),
              const SizedBox(width: AppSpacing.md),
              Text(
                name,
                style: textTheme.bodyLarge?.copyWith(color: colors.onSurface),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(end: AppSpacing.xs),
                  child: Text(
                    valueText,
                    textAlign: TextAlign.end,
                    // `.spp-v`: Figtree 700 20px, line height 1.
                    style: textTheme.titleLarge?.copyWith(
                      height: 1,
                      color: isNormal
                          ? colors.onSurfaceVariant
                          : colors.primary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
              Semantics(
                button: true,
                enabled: !isNormal,
                label: resetLabel,
                onTap: isNormal ? null : onReset,
                excludeSemantics: true,
                child: PillButton(
                  label: l10n.speedPitchReset,
                  icon: AppIcons.restartAlt,
                  style: PillButtonStyle.outline,
                  isSmall: true,
                  onPressed: isNormal ? null : onReset,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          slider,
        ],
      ),
    );
  }
}
