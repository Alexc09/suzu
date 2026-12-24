import 'package:flutter/material.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_theme.dart';

/// A line under the rest (design `.bn-note`, `.bn-block`).
class SongFileNote extends StatelessWidget {
  const SongFileNote(this.text, {super.key, this.color});

  final String text;

  /// Null is the muted colour.
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.md, AppSpacing.xl, 0),
    child: Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.bodyMedium?.copyWith(color: color ?? context.colors.onSurfaceVariant),
    ),
  );
}
