import 'package:flutter/material.dart';

import '../theme/app_dimensions.dart';
import '../theme/app_theme.dart';
import 'soft_buttons.dart';
import 'whole_words.dart';

enum PillButtonStyle {
  filled,
  tonal,
  outline,

  /// Filled in the error colours, for the main button of a red error card (design
  /// `.stg-err .pill-btn.filled`: Backup failed, Battery use: Restricted).
  filledError,
}

/// The design's pill button (spec §2): 48 high (small 40), full radius, icon 20 + label.
/// Filled is `primary`, tonal is `secondaryContainer`, outline has a 1 dp border, filledError is
/// `error`. [height] replaces the usual height (red error cards use 44).
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isIconFilled = false,
    this.style = PillButtonStyle.filled,
    this.isSmall = false,
    this.height,
    this.isSoft = false,
    this.maxLines = 3,
  });

  final String label;

  /// Null disables the button.
  final VoidCallback? onPressed;
  final IconData? icon;

  /// Play's triangle is filled.
  final bool isIconFilled;
  final PillButtonStyle style;
  final bool isSmall;
  final double? height;

  /// Beside Shuffle above a song list (Play, Edit tags): small, 44 high, 16 corners.
  final bool isSoft;

  /// A label that does not fit on one line (large text, a long translation) wraps.
  final int maxLines;

  /// Above and below a label of several lines. One line leaves more room than this.
  static const double _wrappedSide = 4;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final shownHeight =
        height ??
        (isSoft
            ? SoftButtonSizes.headHeight
            : isSmall
            ? AppSizes.pillButtonSmallHeight
            : AppSizes.pillButtonHeight);
    final buttonStyle = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(Size(0, shownHeight)),
      // Small buttons still get a 48 dp touch target.
      tapTargetSize: MaterialTapTargetSize.padded,
      padding: WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: isSmall || isSoft ? 16 : 20, vertical: _wrappedSide),
      ),
      shape: isSoft
          ? const WidgetStatePropertyAll(
              RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(SoftButtonSizes.radius)),
              ),
            )
          : null,
    );
    final child = WholeWords(
      child: Text(
        label,
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
      ),
    );
    final iconWidget = icon == null ? null : Icon(icon, size: 20, fill: isIconFilled ? 1 : 0);

    return switch (style) {
      PillButtonStyle.filled => FilledButton.icon(
        onPressed: onPressed,
        icon: iconWidget,
        label: child,
        style: buttonStyle,
      ),
      PillButtonStyle.filledError => FilledButton.icon(
        onPressed: onPressed,
        icon: iconWidget,
        label: child,
        // Disabled falls back to the usual disabled colours.
        style: buttonStyle.copyWith(
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled) ? null : colors.error,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled) ? null : colors.onError,
          ),
        ),
      ),
      PillButtonStyle.tonal => FilledButton.tonalIcon(
        onPressed: onPressed,
        icon: iconWidget,
        label: child,
        // Disabled falls back to the usual disabled colours, so a disabled tonal pill (Filter's
        // Clear all with nothing picked) no longer looks tappable (design review A10).
        style: buttonStyle.copyWith(
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled) ? null : colors.secondaryContainer,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled) ? null : colors.onSecondaryContainer,
          ),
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
