import 'package:flutter/material.dart';

import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/focus_only_overlay.dart';
import '../../../core/widgets/pressable.dart';

/// What every chip of "EQ & FX" looks like and does under a finger: an icon and words in [decoration],
/// 32 high in a touch target of 48. A press shows no highlight.
class ChipFace extends StatelessWidget {
  const ChipFace({
    super.key,
    required this.icon,
    required this.words,
    required this.ink,
    required this.decoration,
    required this.onTap,
    this.iconColor,
    this.hover = Colors.transparent,
    this.focusNode,
    this.badge,
  });

  final IconData icon;
  final String words;
  final Color ink;
  final Decoration decoration;
  final VoidCallback onTap;

  /// Null: [ink].
  final Color? iconColor;
  final Color hover;
  final FocusNode? focusNode;

  /// Over a corner of the chip, at most [badgeRoom] out of it.
  final Widget? badge;

  static const double badgeRoom = 6;

  /// The icon is 1.3 times the text: 18 at the normal size, and it grows with large text.
  static const double _iconToText = 1.3;
  static const EdgeInsetsDirectional _padding = EdgeInsetsDirectional.only(start: 10, end: 14);

  @override
  Widget build(BuildContext context) {
    final textStyle = context.appText.filterChip.copyWith(color: ink);
    final iconSize = MediaQuery.textScalerOf(context).scale(textStyle.fontSize!) * _iconToText;
    return Pressable(
      onTap: onTap,
      focusNode: focusNode,
      borderRadius: AppRadii.chipRadius,
      overlay: focusOnlyOverlay(context, hover: hover),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.minTouchTarget),
        // Room for the badge, also around a chip that large text makes as high as the target.
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: badgeRoom),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  constraints: const BoxConstraints(minHeight: AppSizes.chipHeight),
                  padding: _padding,
                  decoration: decoration,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: iconSize, color: iconColor ?? ink),
                      const SizedBox(width: AppSpacing.xs),
                      // Large text can be wider than the column in landscape: the words then wrap.
                      Flexible(child: Text(words, style: textStyle)),
                    ],
                  ),
                ),
                ?badge,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
