import 'package:flutter/material.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_theme.dart';

/// Sizes of a sort sheet's rows (design tonal-app.css `.sgroup`, `.srow`; tonal-export.css
/// `.xp-radio`): a rounded card 16 dp from the sheet's sides, rows at least 64 dp high with
/// 10 / 16 dp padding, 16 dp between the parts, and 1 dp lines between rows.
abstract final class SortRowSizes {
  static const double rowMinHeight = 64;
  static const EdgeInsetsDirectional rowPadding = EdgeInsetsDirectional.only(start: 16, end: 14);

  /// The 10 dp above and below go in ListTile's own vertical padding: its content padding comes
  /// on top of [rowMinHeight], which made the rows 84 dp (design review A07).
  static const double rowVerticalPadding = 10;
  static const double gap = 16;
  static const double dividerOpacity = 0.55;

  /// A 20 dp radio circle in a 24 dp box: with the row's 14 dp end padding the circle sits 16 dp
  /// from the card's edge.
  static const VisualDensity radioDensity = VisualDensity(
    horizontal: VisualDensity.minimumDensity,
    vertical: VisualDensity.minimumDensity,
  );
}

/// The rounded card holding a sort sheet's rows, with a line between rows.
class SortRowGroup extends StatelessWidget {
  const SortRowGroup({super.key, required this.children, this.bottomGap = AppSpacing.lg});

  final List<Widget> children;

  /// Space under the card (the Library sheet's Order section sits below it; Sort styles has
  /// nothing below).
  final double bottomGap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final line = colors.outline.withValues(alpha: SortRowSizes.dividerOpacity);
    return Padding(
      padding: EdgeInsets.fromLTRB(AppSpacing.listSide, 0, AppSpacing.listSide, bottomGap),
      child: Material(
        color: colors.surfaceContainer,
        borderRadius: AppRadii.cardRadius,
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) Divider(height: 1, thickness: 1, color: line),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// One choice in a sort sheet: icon (primary when picked), name, hint, radio. Sits inside a
/// [RadioGroup] of [T].
class SortRadioRow<T> extends StatelessWidget {
  const SortRadioRow({
    super.key,
    required this.value,
    required this.icon,
    required this.isPicked,
    required this.title,
    required this.subtitle,
  });

  final T value;
  final IconData icon;
  final bool isPicked;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return RadioListTile<T>(
      value: value,
      controlAffinity: ListTileControlAffinity.trailing,
      contentPadding: SortRowSizes.rowPadding,
      minTileHeight: SortRowSizes.rowMinHeight,
      minVerticalPadding: SortRowSizes.rowVerticalPadding,
      horizontalTitleGap: SortRowSizes.gap,
      visualDensity: SortRowSizes.radioDensity,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      secondary: Icon(icon, color: isPicked ? colors.primary : colors.onSurfaceVariant),
      title: Text(title, style: context.appText.rowTitle),
      subtitle: Text(subtitle, style: context.appText.rowSubtitle),
    );
  }
}
