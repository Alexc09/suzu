import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/settings_group.dart';
import '../../platform/models.dart';
import 'sound_format.dart';

/// Opens "Copy settings to <output>" (design `openCopy`). Returns the id of the output to copy
/// from, or null when closed.
Future<String?> showCopySettingsSheet(
  BuildContext context, {
  required SoundState sound,
  required SoundOutput target,
  required List<double> targets,
}) => showAppBottomSheet<String>(
  context: context,
  builder: (_) => CopySettingsSheet(sound: sound, target: target, targets: targets),
);

/// Every other output with a one-line summary of its settings.
class CopySettingsSheet extends StatelessWidget {
  const CopySettingsSheet({
    super.key,
    required this.sound,
    required this.target,
    required this.targets,
  });

  final SoundState sound;
  final SoundOutput target;

  /// Tuning's loudness targets, to name the chosen one.
  final List<double> targets;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final format = SoundFormat(l10n);
    return BottomSheetFrame(
      title: l10n.soundCopyTitle(format.outputName(target)),
      subtitle: l10n.soundCopySubtitle,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            children: [
              for (final output in sound.outputs)
                if (output.id != target.id)
                  SettingsRow(
                    icon: SoundFormat.outputIcon(output.kind),
                    title: format.outputName(output),
                    subtitle: summaryOf(format, output.sound, targets),
                    onTap: () => Navigator.of(context).pop(output.id),
                  ),
            ],
          ),
        ),
      ),
    );
  }

  /// "Vocal · Levelling Normal", "Custom + AutoEq", "Equalizer off".
  static String summaryOf(SoundFormat format, OutputSound sound, List<double> targets) {
    final l10n = format.l10n;
    final preset = format.presetName(sound.preset);
    final equalizer = !sound.isEqOn
        ? l10n.soundCopyEqOff
        : sound.hasAutoEq
        ? l10n.soundCopyWithAutoEq(preset)
        : preset;
    if (!sound.isLevellingOn) return equalizer;
    final targetIndex = targets.indexOf(sound.targetLufs);
    final targetName = targetIndex < 0
        ? format.signed(sound.targetLufs, isWhole: true)
        : format.targetName(targetIndex);
    return l10n.soundCopyWithLevelling(equalizer, targetName);
  }
}
