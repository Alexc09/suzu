import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/speed_pitch/value_slider.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../data/config/tuning.dart';
import '../../data/sound/eq_math.dart';
import '../../platform/models.dart';
import 'sound_format.dart';
import 'sound_page_state.dart';

/// Sizes of the Sound page (tonal-sound.css).
abstract final class SoundSizes {
  static const double gap = 12;
  static const double mainCardMinHeight = 76;
  static const double viewSwitchHeight = 48;
  static const double presetChipHeight = 36;
  static const double iconTile = 48;
  static const double iconTileRadius = 14;
  static const double pointBadge = 28;
  static const double sourceLineMinHeight = 32;
  static const BorderRadius largeRadius = BorderRadius.all(Radius.circular(AppRadii.large));
}

/// Simple / Advanced (design `snd-seg`).
class SoundViewSwitch extends StatelessWidget {
  const SoundViewSwitch({super.key, required this.view, required this.onChanged});

  final SoundView view;
  final ValueChanged<SoundView> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      label: l10n.soundViewLabel,
      child: SizedBox(
        height: SoundSizes.viewSwitchHeight,
        child: SegmentedButton<SoundView>(
          segments: [
            ButtonSegment(value: SoundView.simple, label: Text(l10n.soundViewSimple)),
            ButtonSegment(value: SoundView.advanced, label: Text(l10n.soundViewAdvanced)),
          ],
          selected: {view},
          showSelectedIcon: false,
          onSelectionChanged: (picked) => onChanged(picked.single),
        ),
      ),
    );
  }
}

/// The Equalizer on/off card: 76 high, `surfaceContainerHigh`, `secondaryContainer` when on.
class EqualizerCard extends StatelessWidget {
  const EqualizerCard({super.key, required this.sound, required this.onChanged});

  final OutputSound sound;
  final ValueChanged<bool> onChanged;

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
                          style: textTheme.titleLarge?.copyWith(color: foreground),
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
                  Switch(value: isOn, onChanged: onChanged),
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
              ),
            ),
            if (name != null)
              Container(
                padding: const EdgeInsetsDirectional.only(start: 10, end: 2),
                decoration: BoxDecoration(
                  color: colors.secondaryContainer,
                  borderRadius: AppRadii.chipRadius,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(AppIcons.headphones, size: 16, color: colors.onSecondaryContainer),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colors.onSecondaryContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    TextButton(onPressed: onRemoveAutoEq, child: Text(l10n.soundAutoEqRemove)),
                  ],
                ),
              ),
          ],
        ),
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

/// A level slider (spec §2 "EQ slider"): name, optional [extra], value in `primary`, a track
/// filled from 0, and the range's ends and 0 below.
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
    return _SliderWithHeader(
      name: name,
      valueText: format.db(value),
      extra: extra,
      slider: ValueSlider(
        label: name,
        value: value.clamp(min, max),
        min: min,
        max: max,
        divisions: ((max - min) / step).round(),
        normalValue: 0,
        marks: [min, 0, max],
        markLabel: (mark) => format.signed(mark, isWhole: true),
        valueText: format.db,
        backgroundColor: context.colors.surfaceContainer,
        onChanged: onChanged,
        onChangeEnd: (_) {},
      ),
    );
  }
}

class _SliderWithHeader extends StatelessWidget {
  const _SliderWithHeader({
    required this.name,
    required this.valueText,
    required this.slider,
    this.extra,
  });

  final String name;
  final String valueText;
  final Widget slider;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(name, style: textTheme.bodyLarge?.copyWith(color: colors.onSurface)),
              ),
              if (extra != null) ...[extra!, const SizedBox(width: AppSpacing.sm)],
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 64),
                child: Text(
                  valueText,
                  textAlign: TextAlign.end,
                  style: textTheme.labelLarge?.copyWith(
                    color: colors.primary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          slider,
        ],
      ),
    );
  }
}

/// Simple: preset chips (+ Custom once edited), then Bass and Treble.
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
    final format = SoundFormat(l10n);
    final isCustom = !SoundTuning.presetIds.contains(sound.preset);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: l10n.soundPresetsLabel,
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final id in SoundTuning.presetIds)
                _PresetChip(
                  label: format.presetName(id),
                  isSelected: sound.preset == id,
                  onTap: () => onPreset(id),
                ),
              if (isCustom)
                _PresetChip(label: l10n.soundPresetCustom, isSelected: true, onTap: () {}),
            ],
          ),
        ),
        const SizedBox(height: SoundSizes.gap),
        SoundCard(
          child: Column(
            children: [
              EqLevelSlider(
                name: l10n.soundBass,
                value: sound.bassDb,
                min: -tuning.gainLimitDb,
                max: tuning.gainLimitDb,
                step: tuning.gainStepDb,
                onChanged: onBass,
              ),
              Divider(height: 13, color: context.colors.outlineVariant.withValues(alpha: 0.45)),
              EqLevelSlider(
                name: l10n.soundTreble,
                value: sound.trebleDb,
                min: -tuning.gainLimitDb,
                max: tuning.gainLimitDb,
                step: tuning.gainStepDb,
                onChanged: onTreble,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({required this.label, required this.isSelected, required this.onTap});

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    inMutuallyExclusiveGroup: true,
    child: FilterChip(
      label: Text(label),
      selected: isSelected,
      showCheckmark: true,
      onSelected: (_) => onTap(),
    ),
  );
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final format = SoundFormat(l10n);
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
                      decoration: BoxDecoration(color: colors.primary, shape: BoxShape.circle),
                      child: Text(
                        '${index! + 1}',
                        style: Theme.of(
                          context,
                        ).textTheme.labelLarge?.copyWith(color: colors.onPrimary),
                      ),
                    ),
                    const SizedBox(width: SoundSizes.gap),
                    Expanded(
                      child: Text(
                        format.point(point),
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: colors.onSurface,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: onDeletePoint,
                      tooltip: l10n.soundRemovePoint(index + 1),
                      icon: const Icon(AppIcons.delete),
                    ),
                  ],
                ),
                _SliderWithHeader(
                  name: l10n.soundWidth,
                  valueText: format.q(point.q),
                  slider: ValueSlider(
                    label: l10n.soundWidth,
                    value: qPosition,
                    min: 0,
                    max: 1,
                    divisions: _qSliderSteps,
                    normalValue: 0,
                    marks: const [0, 1],
                    markLabel: (mark) => mark == 0 ? l10n.soundWidthWide : l10n.soundWidthNarrow,
                    valueText: (_) => format.q(point.q),
                    backgroundColor: colors.surfaceContainer,
                    onChanged: onQPosition,
                    onChangeEnd: (_) {},
                  ),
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
                extra: FilterChip(
                  label: Text(l10n.soundPreampAuto),
                  avatar: sound.isPreampAuto ? null : const Icon(AppIcons.tune, size: 18),
                  selected: sound.isPreampAuto,
                  onSelected: (_) => onPreampAuto(),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 2, bottom: AppSpacing.xs),
                child: Text(
                  l10n.soundPreampCaption,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: AppRadii.cardRadius,
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(AppIcons.touchApp, size: 20, color: colors.primary),
          const SizedBox(width: SoundSizes.gap),
          Expanded(
            child: Text(text, style: context.appText.note.copyWith(color: colors.onSurfaceVariant)),
          ),
        ],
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
                    style: textTheme.bodyMedium?.copyWith(color: colors.onErrorContainer),
                  ),
                  const SizedBox(height: 10),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.error,
                      foregroundColor: colors.onError,
                      minimumSize: const Size(0, AppSizes.pillButtonSmallHeight),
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
                        style: context.appText.rowTitle.copyWith(color: colors.onSurface),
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

/// Loudness levelling: switch, then Target Quiet / Normal / Loud and its caption.
class LevellingGroup extends StatelessWidget {
  const LevellingGroup({
    super.key,
    required this.sound,
    required this.targets,
    required this.isFlashing,
    required this.onLevelling,
    required this.onTarget,
  });

  final OutputSound sound;
  final List<double> targets;

  /// Outlined in `primary` for a moment when Settings › Loudness levelling opened the page.
  final bool isFlashing;
  final ValueChanged<bool> onLevelling;
  final ValueChanged<double> onTarget;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final format = SoundFormat(l10n);
    final isReduced = AppMotion.isReduced(context);
    final Widget options = !sound.isLevellingOn
        ? const SizedBox(width: double.infinity)
        : Padding(
            padding: const EdgeInsets.fromLTRB(56, 0, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2, bottom: AppSpacing.sm),
                  child: Text(
                    l10n.soundTarget,
                    style: context.appText.note.copyWith(color: colors.onSurfaceVariant),
                  ),
                ),
                Semantics(
                  label: l10n.soundTargetLabel,
                  child: SegmentedButton<double>(
                    segments: [
                      for (final (index, target) in targets.indexed)
                        ButtonSegment(
                          value: target,
                          // Name over number, shrunk to fit if needed: on one line the
                          // number was cut off at large text (R1-C04).
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '${format.targetName(index)}\n'
                              '${format.signed(target, isWhole: true)}',
                              maxLines: 2,
                              softWrap: false,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                    ],
                    selected: {if (targets.contains(sound.targetLufs)) sound.targetLufs},
                    emptySelectionAllowed: true,
                    showSelectedIcon: false,
                    onSelectionChanged: (picked) {
                      if (picked.isNotEmpty) onTarget(picked.single);
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Text(
                    l10n.soundTargetCaption,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          );
    return AnimatedContainer(
      duration: isReduced ? Duration.zero : const Duration(milliseconds: 350),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: AppRadii.cardRadius,
        border: Border.all(
          color: isFlashing ? colors.primary : Colors.transparent,
          width: 3,
          strokeAlign: BorderSide.strokeAlignOutside,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MergeSemantics(
              child: InkWell(
                onTap: () => onLevelling(!sound.isLevellingOn),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 64),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: 10),
                    child: Row(
                      children: [
                        Icon(AppIcons.equalizer, color: colors.onSurfaceVariant),
                        const SizedBox(width: AppSpacing.lg),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.soundLevelling,
                                style: context.appText.rowTitle.copyWith(color: colors.onSurface),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l10n.soundLevellingSubtitle,
                                style: context.appText.rowSubtitle.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Switch(value: sound.isLevellingOn, onChanged: onLevelling),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // A zero-length AnimatedSize re-dirties its own layout, so reduced motion skips it.
            if (isReduced)
              options
            else
              AnimatedSize(
                duration: AppMotion.standard.settleDuration,
                curve: AppMotion.standard.curve,
                alignment: Alignment.topCenter,
                child: options,
              ),
          ],
        ),
      ),
    );
  }
}
