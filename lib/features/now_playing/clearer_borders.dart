import 'package:flutter/material.dart';

/// On the soft cover, the lines around "Song info" and the dashed tag are 34% text colour
/// (tonal-liquid.css `.lq .player :is(.pill-btn.outline, .tag-chip)`).
class ClearerBorders extends StatelessWidget {
  const ClearerBorders({super.key, required this.child});

  final Widget child;

  static const double _share = 0.34;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurface.withValues(alpha: _share);
    return Theme(
      data: theme.copyWith(
        colorScheme: theme.colorScheme.copyWith(outlineVariant: color),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: theme.outlinedButtonTheme.style?.copyWith(
            side: WidgetStatePropertyAll(BorderSide(color: color)),
          ),
        ),
      ),
      child: child,
    );
  }
}
