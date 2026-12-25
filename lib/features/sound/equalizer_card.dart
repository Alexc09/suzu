import 'package:flutter/material.dart';
import 'package:music_player/core/glass/glass.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/whole_words.dart';
import '../../platform/models.dart';
import 'sound_format.dart';
import 'sound_styles.dart';

/// The Equalizer on/off card: 76 high, `surfaceContainerHigh`, `secondaryContainer` when on.
class EqualizerCard extends StatelessWidget {
  const EqualizerCard({super.key, required this.sound, required this.onChanged});

  final OutputSound sound;
  final ValueChanged<bool> onChanged;

  /// Figtree 700 20 / 26 (S.css `.snd-main-t b`).
  static const double _titleHeight = 26 / 20;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final isOn = sound.isEqOn;
    final foreground = isOn ? colors.onSecondaryContainer : colors.onSurface;
    return MergeSemantics(
      child: AnimatedContainer(
        duration: AppMotion.isReduced(context) ? Duration.zero : const Duration(milliseconds: 260),
        constraints: const BoxConstraints(minHeight: SoundSizes.mainCardMinHeight),
        decoration: BoxDecoration(
          color: isOn ? colors.secondaryContainer : colors.surfaceContainerHigh,
          borderRadius: SoundSizes.largeRadius,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: SoundSizes.largeRadius,
            onTap: () => onChanged(!isOn),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 20, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        WholeWords(
                          child: Text(
                            AppLocalizations.of(context).soundEqualizer,
                            style: textTheme.titleLarge?.copyWith(
                              color: foreground,
                              height: _titleHeight,
                            ),
                          ),
                        ),
                        Text(
                          SoundFormat(AppLocalizations.of(context)).eqSubtitle(sound),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.appText.note.copyWith(
                            color: foreground.withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.lg),
                  GlassSwitch(
                    value: isOn,
                    onChanged: onChanged,
                    surface: isOn ? colors.secondaryContainer : colors.surfaceContainerHigh,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
