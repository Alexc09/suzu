import 'package:flutter/material.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_theme.dart';

/// A card of rows inside a sheet (design `.sgroup` on the page background, as in `.pl-add` and
/// `.im-missing`): radius 16, 16 from the sides, rows split by 55% dividers. [margin] defaults to
/// the Add to playlist card's (4 above, nothing below).
class SheetListCard extends StatelessWidget {
  const SheetListCard({super.key, required this.children, this.margin = addToPlaylistMargin});

  final List<Widget> children;
  final EdgeInsets margin;

  /// `.pl-add { margin: 4px 16px 0 }`.
  static const EdgeInsets addToPlaylistMargin = EdgeInsets.fromLTRB(
    AppSpacing.listSide,
    AppSpacing.xs,
    AppSpacing.listSide,
    0,
  );

  /// `.sgroup { margin: 0 16px 16px }`.
  static const EdgeInsets groupMargin = EdgeInsets.fromLTRB(
    AppSpacing.listSide,
    0,
    AppSpacing.listSide,
    AppSpacing.lg,
  );

  static const double _dividerOpacity = 0.55;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final divider = Divider(
      height: 1,
      thickness: 1,
      color: colors.outlineVariant.withValues(alpha: _dividerOpacity),
    );
    return Container(
      margin: margin,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: colors.surface, borderRadius: AppRadii.cardRadius),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, child) in children.indexed) ...[if (index > 0) divider, child],
          ],
        ),
      ),
    );
  }
}
