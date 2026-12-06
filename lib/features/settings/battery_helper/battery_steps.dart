import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import 'phone_maker.dart';

/// "Steps for your phone": the brand buttons (Samsung, Xiaomi, Pixel, Other), the numbered
/// steps for the shown brand, and its note (design `battery-brand`, `battery-steps-*`).
class BatterySteps extends StatelessWidget {
  const BatterySteps({super.key, required this.shownMaker, required this.onPickMaker});

  final PhoneMaker shownMaker;
  final ValueChanged<PhoneMaker> onPickMaker;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final steps = _stepsOf(l10n, shownMaker).split('\n');
    final note = switch (shownMaker) {
      PhoneMaker.pixel => l10n.batteryNotePixel,
      PhoneMaker.other => l10n.batteryNoteOther,
      PhoneMaker.samsung || PhoneMaker.xiaomi => null,
    };
    final stepStyle = Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurface);
    final numberStyle = stepStyle?.copyWith(color: colors.primary, fontWeight: FontWeight.w700);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.textSide,
            AppSpacing.md,
            AppSpacing.textSide,
            AppSpacing.sm,
          ),
          child: Semantics(
            header: true,
            child: Text(
              l10n.batteryStepsHeader,
              style: context.appText.groupLabel.copyWith(color: colors.primary),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.listSide,
            0,
            AppSpacing.listSide,
            AppSpacing.md,
          ),
          child: Semantics(
            label: l10n.batteryPhoneBrand,
            child: SegmentedButton<PhoneMaker>(
              segments: [
                for (final maker in PhoneMaker.values)
                  ButtonSegment(
                    value: maker,
                    // Shrinks to fit instead of breaking "Samsung" at large text (R1-C03).
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(_brandName(l10n, maker), maxLines: 1, softWrap: false),
                    ),
                  ),
              ],
              selected: {shownMaker},
              // Design `.stg-brand .seg button` (tonal-settings.css:91): at least 44 high,
              // padding 4 6.
              style: const ButtonStyle(
                minimumSize: WidgetStatePropertyAll(Size(0, 44)),
                padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 6, vertical: 4)),
              ),
              showSelectedIcon: true,
              selectedIcon: const Icon(AppIcons.check),
              onSelectionChanged: (picked) => onPickMaker(picked.single),
            ),
          ),
        ),
        Container(
          margin: const EdgeInsets.fromLTRB(
            AppSpacing.listSide,
            0,
            AppSpacing.listSide,
            AppSpacing.sm,
          ),
          padding: const EdgeInsets.fromLTRB(AppSpacing.textSide, 14, AppSpacing.textSide, 14),
          decoration: BoxDecoration(
            color: colors.surfaceContainer,
            borderRadius: AppRadii.cardRadius,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (index, step) in steps.indexed)
                Padding(
                  padding: EdgeInsets.only(top: index == 0 ? 0 : 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 24, child: Text('${index + 1}.', style: numberStyle)),
                      Expanded(child: Text(step, style: stepStyle)),
                    ],
                  ),
                ),
            ],
          ),
        ),
        if (note != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.xs, AppSpacing.xl, 0),
            child: Row(
              children: [
                Icon(AppIcons.info, size: 18, color: colors.onSurfaceVariant),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    note,
                    style: context.appText.note.copyWith(color: colors.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }

  static String _brandName(AppLocalizations l10n, PhoneMaker maker) => switch (maker) {
    PhoneMaker.samsung => l10n.batteryBrandSamsung,
    PhoneMaker.xiaomi => l10n.batteryBrandXiaomi,
    PhoneMaker.pixel => l10n.batteryBrandPixel,
    PhoneMaker.other => l10n.batteryBrandOther,
  };

  /// One step per line, with the app's name filled in.
  static String _stepsOf(AppLocalizations l10n, PhoneMaker maker) => switch (maker) {
    PhoneMaker.samsung => l10n.batteryStepsSamsung(l10n.appTitle),
    PhoneMaker.xiaomi => l10n.batteryStepsXiaomi(l10n.appTitle),
    PhoneMaker.pixel => l10n.batteryStepsPixel(l10n.appTitle),
    PhoneMaker.other => l10n.batteryStepsOther(l10n.appTitle),
  };
}
