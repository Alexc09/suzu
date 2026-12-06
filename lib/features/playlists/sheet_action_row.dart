import 'package:flutter/widgets.dart';

import '../../core/theme/app_dimensions.dart';

/// A sheet's buttons side by side, sharing the width (design `.sheet-actions.xp-actions`:
/// padding 16 16 4, buttons flex 1, 8 apart).
class SheetActionRow extends StatelessWidget {
  const SheetActionRow({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.xs),
    child: Row(
      children: [
        for (final (index, child) in children.indexed) ...[
          if (index > 0) const SizedBox(width: AppSpacing.sm),
          Expanded(child: child),
        ],
      ],
    ),
  );
}
