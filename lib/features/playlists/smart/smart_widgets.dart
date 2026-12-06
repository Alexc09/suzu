import 'package:flutter/material.dart';

import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/tab_page_scaffold.dart';

/// The big title with a muted line under it (design `.large-title` + `.large-sub`: 14/20, 6
/// under the title's text, 18 above what follows).
class TitleWithSubtitle extends StatelessWidget {
  const TitleWithSubtitle({super.key, required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  /// `.large-sub { margin-top: -14px }`, against the title's 20 below.
  static const double _lift = 14;
  static const double _bottomGap = 18;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      LargePageTitle(title),
      // Drawn 14 higher, with 14 less below, so the space it takes matches where it shows.
      Transform.translate(
        offset: const Offset(0, -_lift),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.textSide,
            0,
            AppSpacing.textSide,
            _bottomGap - _lift,
          ),
          child: Text(
            subtitle,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
          ),
        ),
      ),
    ],
  );
}

/// A rule as a chip on a smart playlist's page (design `.rule`: 32 high, radius 8,
/// `secondaryContainer`, 13 dp, the operator bold).
class RuleChip extends StatelessWidget {
  const RuleChip({super.key, required this.span});

  final TextSpan span;

  static const double _sidePadding = 12;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      constraints: const BoxConstraints(minHeight: AppSizes.chipHeight),
      padding: const EdgeInsets.symmetric(horizontal: _sidePadding),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: AppRadii.chipRadius,
      ),
      child: Text.rich(
        span,
        style: context.appText.rowSubtitle.copyWith(color: colors.onSecondaryContainer),
      ),
    );
  }
}

/// A muted line with an `info` icon (design `.why`: icon 18, 10 apart, 13/18). [margin] is the
/// design's margin for the place it shows in.
class InfoLine extends StatelessWidget {
  const InfoLine({super.key, required this.text, this.isOnPage = false, this.margin});

  final String text;

  /// On a page (20 from the sides, 12 below) rather than in a sheet (24 from the sides).
  final bool isOnPage;
  final EdgeInsets? margin;

  static const double _iconSize = 18;
  static const double _gap = 10;

  /// `.why` in a sheet: 0 24 8 (`.sp-hint`, `.sp-aioff`).
  static const EdgeInsets sheetMargin = EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, 8);

  /// `.why` on a page: 0 20 12.
  static const EdgeInsets pageMargin = EdgeInsets.fromLTRB(
    AppSpacing.textSide,
    0,
    AppSpacing.textSide,
    AppSpacing.md,
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: margin ?? (isOnPage ? pageMargin : sheetMargin),
      child: Row(
        children: [
          Icon(AppIcons.info, size: _iconSize, color: colors.onSurfaceVariant),
          const SizedBox(width: _gap),
          Expanded(
            child: Text(
              text,
              style: context.appText.rowSubtitle.copyWith(color: colors.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}
