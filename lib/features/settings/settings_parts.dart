import 'package:flutter/material.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_theme.dart';

/// One fact of a [SettingsInfoCard]: an icon, a bold line and an optional smaller line.
typedef SettingsFact = ({IconData icon, String title, String? text});

/// A rounded card of facts (design `.info` / `.irow`, tonal-app.css:379-385): rows with a 22 dp
/// muted icon, gap 14, padding 12 16, a 15/21 medium line and a 12/16 muted line, split by 55%
/// dividers. In sheets it sits on the page colour (`--bg`).
class SettingsInfoCard extends StatelessWidget {
  const SettingsInfoCard({super.key, required this.facts});

  final List<SettingsFact> facts;

  static const double _iconSize = 22;
  static const double _iconTop = 1;
  static const double _gap = 14;
  static const double _rowVertical = 12;
  static const double _dividerOpacity = 0.55;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.appText;
    final divider = Divider(
      height: 1,
      thickness: 1,
      color: colors.outlineVariant.withValues(alpha: _dividerOpacity),
    );
    return Container(
      margin: const EdgeInsets.fromLTRB(AppSpacing.listSide, AppSpacing.xs, AppSpacing.listSide, 0),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: colors.surface, borderRadius: AppRadii.cardRadius),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, fact) in facts.indexed) ...[
            if (index > 0) divider,
            MergeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: _rowVertical,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: _iconTop),
                      child: Icon(fact.icon, size: _iconSize, color: colors.onSurfaceVariant),
                    ),
                    const SizedBox(width: _gap),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            fact.title,
                            style: text.rowTitle.copyWith(color: colors.onSurface, height: 21 / 15),
                          ),
                          if (fact.text case final small?)
                            Text(
                              small,
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                                fontSize: 12,
                                height: 16 / 12,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A sheet's buttons (design `.sheet-actions.stg-actions`, tonal-app.css:396-397 and
/// tonal-settings.css:58): equal widths filling the row, gap 12, padding 16 16 4.
class SettingsSheetActions extends StatelessWidget {
  const SettingsSheetActions(this.children, {super.key});

  final List<Widget> children;

  static const double _gap = 12;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.xs),
    child: Row(
      children: [
        for (final (index, child) in children.indexed) ...[
          if (index > 0) const SizedBox(width: _gap),
          Expanded(child: child),
        ],
      ],
    ),
  );
}

/// Small pill buttons on Settings sub-pages are 44 high (design `[data-page^="stg-"]
/// .pill-btn.sm`, tonal-settings.css:72); on the main Settings list they stay 40.
const double settingsSubPageSmallButtonHeight = 44;

/// Segmented buttons on Settings sub-pages (design tonal-settings.css:9, 74): 44 high, padding
/// 0 12, at least 48 wide.
const ButtonStyle settingsSegmentedButtonStyle = ButtonStyle(
  minimumSize: WidgetStatePropertyAll(Size(48, 44)),
  fixedSize: WidgetStatePropertyAll(Size.fromHeight(44)),
  padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 12)),
  visualDensity: VisualDensity.standard,
  tapTargetSize: MaterialTapTargetSize.padded,
);
