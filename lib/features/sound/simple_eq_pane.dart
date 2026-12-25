import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../data/config/tuning.dart';
import '../../platform/models.dart';
import 'sound_controls.dart';
import 'sound_presets.dart';
import 'sound_styles.dart';

/// Simple: preset chips (and Custom once edited), then Bass and Treble.
class SimpleEqPane extends StatelessWidget {
  const SimpleEqPane({
    super.key,
    required this.sound,
    required this.tuning,
    required this.onPreset,
    required this.onBass,
    required this.onTreble,
  });

  final OutputSound sound;
  final SoundTuning tuning;
  final ValueChanged<String> onPreset;
  final ValueChanged<double> onBass;
  final ValueChanged<double> onTreble;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    EqLevelSlider level(String name, double value, ValueChanged<double> onChanged) => EqLevelSlider(
      name: name,
      value: value,
      min: -tuning.gainLimitDb,
      max: tuning.gainLimitDb,
      step: tuning.gainStepDb,
      onChanged: onChanged,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SoundPresetChips(preset: sound.preset, onPreset: onPreset),
        const SizedBox(height: SoundSizes.gap),
        SoundCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              level(l10n.soundBass, sound.bassDb, onBass),
              const SliderDivider(),
              level(l10n.soundTreble, sound.trebleDb, onTreble),
            ],
          ),
        ),
      ],
    );
  }
}

/// The line between two sliders: 6 below the first, 1 dp at 45 % (S.css `.snd-sl + .snd-sl`).
class SliderDivider extends StatelessWidget {
  const SliderDivider({super.key});

  static const double _above = 6;
  static const double _opacity = 0.45;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: _above),
    child: Container(
      height: SoundSizes.outlineWidth,
      color: context.colors.outline.withValues(alpha: _opacity),
    ),
  );
}
