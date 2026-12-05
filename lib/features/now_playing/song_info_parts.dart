import 'package:flutter/material.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';

/// Hint badges and the "Fixed by you" mark have radius 6 (spec §2).
const double songInfoBadgeCorner = 6;
const BorderRadius songInfoBadgeRadius = BorderRadius.all(
  Radius.circular(songInfoBadgeCorner),
);

/// Info block rows: icon 22 (spec §2 "Info block").
const double songInfoRowIconSize = 22;

/// Spec §2 "Fixed by you" mark.
class SongInfoFixedMark extends StatelessWidget {
  const SongInfoFixedMark({super.key, required this.label});

  /// Spec §2: 24 high, radius 6.
  static const double _height = 24;

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      constraints: const BoxConstraints(minHeight: _height),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      decoration: BoxDecoration(
        color: colors.primary,
        borderRadius: songInfoBadgeRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(AppIcons.done, size: 14, color: colors.onPrimary),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.labelSmall?.copyWith(color: colors.onPrimary),
          ),
        ],
      ),
    );
  }
}
