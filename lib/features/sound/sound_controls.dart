import 'package:flutter/material.dart';

import 'package:music_player/core/glass/glass.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/dashed_border.dart';
import '../../data/config/tuning.dart';
import '../../data/sound/eq_math.dart';
import '../../platform/models.dart';
import 'sound_format.dart';
import 'sound_level_slider.dart';
import 'sound_pills.dart';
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
                        Text(
                          AppLocalizations.of(context).soundEqualizer,
                          style: textTheme.titleLarge?.copyWith(
                            color: foreground,
                            height: _titleHeight,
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

/// The line above the graph: "Response" or "Parametric · 3 of 10 points", and the AutoEq chip.
class CurveSourceLine extends StatelessWidget {
  const CurveSourceLine({
    super.key,
    required this.sound,
    required this.isAdvanced,
    required this.maxPoints,
    required this.autoEqName,
    required this.onRemoveAutoEq,
  });

  final OutputSound sound;
  final bool isAdvanced;
  final int maxPoints;

  /// "AutoEq · Sennheiser HD 600 (oratory1990)", or null without a correction.
  final String? autoEqName;
  final VoidCallback onRemoveAutoEq;

  /// S.css `.snd-src-l`: letter-spacing .02em of 12 px.
  static const double _labelLetterSpacing = 0.24;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final name = autoEqName;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: SoundSizes.sourceLineMinHeight),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          spacing: AppSpacing.sm,
          runSpacing: 6,
          children: [
            Text(
              isAdvanced
                  ? l10n.soundSourceParametric(sound.points.length, maxPoints)
                  : l10n.soundSourceResponse,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
                fontWeight: FontWeight.w600,
                letterSpacing: _labelLetterSpacing,
              ),
            ),
            if (name != null) _AutoEqSourceChip(name: name, onRemove: onRemoveAutoEq),
          ],
        ),
      ),
    );
  }
}

/// The AutoEq chip above the curve (S.css `.snd-src-a`): 32 high, radius 8, 6 between its
/// parts, with a 28-high Remove (radius 6, 10 at the sides, 650 12 px).
class _AutoEqSourceChip extends StatelessWidget {
  const _AutoEqSourceChip({required this.name, required this.onRemove});

  final String name;
  final VoidCallback onRemove;

  static const double _gap = 6;
  static const double _icon = 16;
  static const BorderRadius _removeRadius = BorderRadius.all(Radius.circular(6));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textStyle = SoundText.chip12(context);
    return Container(
      height: SoundSizes.sourceChipHeight,
      padding: const EdgeInsetsDirectional.only(start: 10, end: 2),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: AppRadii.chipRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(AppIcons.headphones, size: _icon, color: colors.onSecondaryContainer),
          const SizedBox(width: _gap),
          Flexible(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textStyle.copyWith(
                color: colors.onSecondaryContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: _gap),
          Semantics(
            button: true,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: _removeRadius,
                onTap: onRemove,
                child: Container(
                  height: SoundSizes.sourceRemoveHeight,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  alignment: Alignment.center,
                  child: Text(
                    l10n.soundAutoEqRemove,
                    style: textStyle.copyWith(color: SoundAccent.removeColor(colors)),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A rounded card on `surfaceContainer` (design `snd-card`).
class SoundCard extends StatelessWidget {
  const SoundCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding ?? const EdgeInsets.fromLTRB(20, 8, 20, 12),
    decoration: BoxDecoration(
      color: context.colors.surfaceContainer,
      borderRadius: SoundSizes.largeRadius,
    ),
    child: child,
  );
}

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

  /// S.css `.snd-presets`: 4 above and below the chips.
  static const double _presetRowPadding = 4;
  static const double _presetGap = 6;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final format = SoundFormat(l10n);
    final isCustom = !SoundTuning.presetIds.contains(sound.preset);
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
        Semantics(
          label: l10n.soundPresetsLabel,
          container: true,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: _presetRowPadding),
            child: Wrap(
              spacing: _presetGap,
              runSpacing: AppSpacing.sm,
              children: [
                for (final id in SoundTuning.presetIds)
                  SoundPresetChip(
                    label: format.presetName(id),
                    isSelected: sound.preset == id,
                    onTap: () => onPreset(id),
                  ),
                // Keeps its place while hidden, so it never pushes the sliders down during a drag.
                Visibility(
                  visible: isCustom,
                  maintainSize: true,
                  maintainState: true,
                  maintainAnimation: true,
                  child: SoundPresetChip(
                    label: l10n.soundPresetCustom,
                    isSelected: true,
                    onTap: () {},
                  ),
                ),
              ],
            ),
          ),
        ),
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

/// A level slider in dB: −12 … +12 with 0 in the middle (spec §2 "EQ slider").
class EqLevelSlider extends StatelessWidget {
  const EqLevelSlider({
    super.key,
    required this.name,
    required this.value,
    required this.min,
    required this.max,
    required this.step,
    required this.onChanged,
    this.extra,
  });

  final String name;
  final double value;
  final double min;
  final double max;
  final double step;
  final ValueChanged<double> onChanged;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final format = SoundFormat(AppLocalizations.of(context));
    return SoundSlider(
      name: name,
      valueText: format.db(value),
      value: value,
      min: min,
      max: max,
      divisions: ((max - min) / step).round(),
      zeroValue: 0,
      marks: [min, 0, max],
      markLabel: (mark) => format.signed(mark, isWhole: true),
      semanticValue: format.db,
      onChanged: onChanged,
      extra: extra,
    );
  }
}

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

/// "Some songs may distort." with "Lower preamp" (design `snd-clip`).
class ClipWarningCard extends StatelessWidget {
  const ClipWarningCard({super.key, required this.lowerByDb, required this.onLowerPreamp});

  final double lowerByDb;
  final VoidCallback onLowerPreamp;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final amount = SoundFormat(l10n).signed(lowerByDb).replaceFirst('+', '');
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        decoration: BoxDecoration(
          color: colors.errorContainer,
          borderRadius: SoundSizes.largeRadius,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(AppIcons.volumeUp, size: 22, color: colors.error),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.soundClipTitle,
                    style: textTheme.titleSmall?.copyWith(color: colors.onErrorContainer),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.soundClipBody(amount),
                    style: context.appText.body13.copyWith(color: colors.onErrorContainer),
                  ),
                  const SizedBox(height: 10),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.error,
                      foregroundColor: colors.onError,
                      minimumSize: const Size(0, AppSizes.pillButtonSmallHeight),
                      // A.css `.pill-btn.sm`: 16 at the sides.
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                    ),
                    onPressed: onLowerPreamp,
                    child: Text(l10n.soundLowerPreamp),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Find your headphones" / "Headphone correction" (design `snd-aeq`).
/// On an output where headphone correction makes no sense (the phone speaker) it is greyed
/// out, cannot be tapped, and says why ([unavailableReason]).
class AutoEqRow extends StatelessWidget {
  const AutoEqRow({
    super.key,
    required this.appliedName,
    required this.onTap,
    this.unavailableReason,
  });

  /// "AutoEq · Sony WH-1000XM4 (oratory1990)", or null when none is applied.
  final String? appliedName;
  final VoidCallback onTap;

  /// "Only for headphones, not the phone speaker.", or null when correction can be used.
  final String? unavailableReason;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final name = appliedName;
    final reason = unavailableReason;
    final isAvailable = reason == null;
    final row = Material(
      color: colors.surfaceContainer,
      borderRadius: SoundSizes.largeRadius,
      child: InkWell(
        borderRadius: SoundSizes.largeRadius,
        onTap: isAvailable ? onTap : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: SoundSizes.mainCardMinHeight),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            child: Row(
              children: [
                Container(
                  width: SoundSizes.iconTile,
                  height: SoundSizes.iconTile,
                  decoration: BoxDecoration(
                    color: colors.secondaryContainer,
                    borderRadius: BorderRadius.circular(SoundSizes.iconTileRadius),
                  ),
                  child: Icon(AppIcons.headphones, color: colors.onSecondaryContainer),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name == null || !isAvailable
                            ? l10n.soundFindHeadphones
                            : l10n.soundHeadphoneCorrection,
                        style: context.appText.rowTitle.copyWith(
                          color: colors.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        reason ?? name ?? l10n.soundFindHeadphonesSubtitle,
                        style: context.appText.rowSubtitle.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                if (isAvailable) Icon(AppIcons.chevronRight, color: colors.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
    return isAvailable ? row : Opacity(opacity: _unavailableOpacity, child: row);
  }

  static const double _unavailableOpacity = 0.55;
}
