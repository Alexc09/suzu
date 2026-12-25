import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/dashed_border.dart';
import '../../data/config/tuning.dart';
import '../../data/sound/eq_math.dart';
import '../../platform/models.dart';
import 'sound_controls.dart';
import 'sound_format.dart';
import 'sound_level_slider.dart';
import 'sound_pills.dart';
import 'sound_styles.dart';

/// Advanced: the hint or the chosen point's card, then the preamp.
class AdvancedEqPane extends StatelessWidget {
  const AdvancedEqPane({
    super.key,
    required this.sound,
    required this.tuning,
    required this.selectedPoint,
    required this.qPosition,
    required this.onQPosition,
    required this.onDeletePoint,
    required this.onPreamp,
    required this.onPreampAuto,
  });

  final OutputSound sound;
  final SoundTuning tuning;
  final int? selectedPoint;

  /// The chosen point's place on the Width slider, 0…1.
  final double qPosition;
  final ValueChanged<double> onQPosition;
  final VoidCallback onDeletePoint;
  final ValueChanged<double> onPreamp;
  final VoidCallback onPreampAuto;

  static const int _qSliderSteps = 1000;

  /// S.css `.snd-pchip .snd-sl`: 4 at the end side.
  static const double _widthSliderEnd = 4;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final format = SoundFormat(l10n);
    final accent = SoundAccentScope.of(context);
    final index = selectedPoint;
    final point = index != null && index < sound.points.length ? sound.points[index] : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (point == null)
          _Hint(text: l10n.soundPointHint(tuning.maxPoints))
        else
          SoundCard(
            padding: const EdgeInsets.fromLTRB(16, 6, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: SoundSizes.pointBadge,
                      height: SoundSizes.pointBadge,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
                      child: Text(
                        '${index! + 1}',
                        style: SoundText.pointBadge(
                          context,
                        ).copyWith(color: colors.surfaceContainer),
                      ),
                    ),
                    const SizedBox(width: SoundSizes.gap),
                    Expanded(
                      child: Text(
                        format.point(point),
                        style: SoundText.pointValue(context).copyWith(color: colors.onSurface),
                      ),
                    ),
                    IconButton(
                      onPressed: onDeletePoint,
                      tooltip: l10n.soundRemovePoint(index + 1),
                      icon: const Icon(AppIcons.delete),
                    ),
                  ],
                ),
                SoundSlider(
                  name: l10n.soundWidth,
                  valueText: format.q(point.q),
                  value: qPosition,
                  min: 0,
                  max: 1,
                  divisions: _qSliderSteps,
                  zeroValue: null,
                  marks: const [0, 1],
                  markLabel: (mark) => mark == 0 ? l10n.soundWidthWide : l10n.soundWidthNarrow,
                  semanticValue: (_) => format.q(point.q),
                  onChanged: onQPosition,
                  endPadding: _widthSliderEnd,
                ),
              ],
            ),
          ),
        const SizedBox(height: SoundSizes.gap),
        SoundCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              EqLevelSlider(
                name: l10n.soundPreamp,
                value: EqMath.preampOf(sound),
                min: tuning.preampMinDb,
                max: tuning.preampMaxDb,
                step: tuning.gainStepDb,
                onChanged: onPreamp,
                extra: SoundAutoToggle(
                  label: l10n.soundPreampAuto,
                  isOn: sound.isPreampAuto,
                  onTap: onPreampAuto,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 2, bottom: AppSpacing.xs),
                child: Text(
                  l10n.soundPreampCaption,
                  style: context.appText.caption.copyWith(color: colors.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The point hint (S.css `.snd-hint`): a dashed 1 dp outline, radius 16, 13 / 19 text.
class _Hint extends StatelessWidget {
  const _Hint({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return CustomPaint(
      painter: DashedBorderPainter(color: colors.outline, radius: AppRadii.card),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(AppIcons.touchApp, size: 20, color: colors.primary),
            const SizedBox(width: SoundSizes.gap),
            Expanded(
              child: Text(
                text,
                style: context.appText.body13.copyWith(color: colors.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
