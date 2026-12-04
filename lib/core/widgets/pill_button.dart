import 'package:flutter/material.dart';

import '../theme/app_dimensions.dart';
import '../theme/app_theme.dart';

enum PillButtonStyle { filled, tonal, outline }

/// The design's pill button (spec §2): 48 high (small 40), full radius, icon 20 + label.
/// Filled is `primary`, tonal is `secondaryContainer`, outline has a 1 dp border.
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.style = PillButtonStyle.filled,
    this.isSmall = false,
  });

  final String label;

  /// Null disables the button.
  final VoidCallback? onPressed;
  final IconData? icon;
  final PillButtonStyle style;
  final bool isSmall;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final height = isSmall ? AppSizes.pillButtonSmallHeight : AppSizes.pillButtonHeight;
    final buttonStyle = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(Size(0, height)),
      // Small buttons still get a 48 dp touch target.
      tapTargetSize: MaterialTapTargetSize.padded,
      padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: isSmall ? 16 : 20)),
    );
    final child = Text(label, maxLines: 1, overflow: TextOverflow.ellipsis);
    final iconWidget = icon == null ? null : Icon(icon, size: 20);

    return switch (style) {
      PillButtonStyle.filled => FilledButton.icon(
        onPressed: onPressed,
        icon: iconWidget,
        label: child,
        style: buttonStyle,
      ),
      PillButtonStyle.tonal => FilledButton.tonalIcon(
        onPressed: onPressed,
        icon: iconWidget,
        label: child,
        style: buttonStyle.copyWith(
          backgroundColor: WidgetStatePropertyAll(colors.secondaryContainer),
          foregroundColor: WidgetStatePropertyAll(colors.onSecondaryContainer),
        ),
      ),
      PillButtonStyle.outline => OutlinedButton.icon(
        onPressed: onPressed,
        icon: iconWidget,
        label: child,
        style: buttonStyle,
      ),
    };
  }
}
