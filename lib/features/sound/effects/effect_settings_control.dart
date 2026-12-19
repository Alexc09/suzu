import 'package:flutter/material.dart';

import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';

/// The control on an effect's tile that opens and closes its settings (design §1j part 8).
///
/// The user is still choosing its look among four (Plain icon, Corner tab, Arrow, Strip below). This
/// file is the one place that look lives; until the pick it is version 1, "Plain icon": a `tune`
/// icon of 22 at the tile's top end, no circle or border, in the tile's text colour, filled and in
/// primary while open. A dot says the effect's settings differ from the standard.
abstract final class EffectSettingsControl {
  /// From the tile's end side to the middle of the control: the settings' arrow points there.
  static const double middleFromEnd = 20;

  static const double _iconSize = 22;

  /// How far the tile's words keep from the icon. At 7 the amount ("70%") read as running into it.
  static const double clearance = 12;

  /// In narrow tiles, where the longest amount ("100%") needs it.
  static const double leastClearance = 10;

  /// The room the tile's words leave free at the end side, for the control.
  static const double faceEnd = middleFromEnd + _iconSize / 2 + clearance;
  static double faceEndWith(double clearance) => middleFromEnd + _iconSize / 2 + clearance;

  /// The icon's middle from the tile's top.
  static const double _middleFromTop = 24;

  /// The icon's lower edge from the tile's top: words below it start under this.
  static const double bottomFromTop = _middleFromTop + _iconSize / 2;
  static const double _dotSize = 8;
  static const double _dotRing = 2;
  static const double _dotTop = 7;
  static const double _dotEnd = 5;
}

/// What the control shows, inside the tile's words. The tile draws its words twice, on the empty
/// and on the filled part; [isOnFill] is the copy on the filled part, in the fill's text colour.
class EffectSettingsMark extends StatelessWidget {
  const EffectSettingsMark({
    super.key,
    required this.isOpen,
    required this.isChanged,
    required this.isOnFill,
    required this.textColor,
  });

  final bool isOpen;

  /// The effect's settings differ from the standard: a dot.
  final bool isChanged;
  final bool isOnFill;

  /// The tile's words' colour on this copy.
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final iconColor = isOpen && !isOnFill ? colors.primary : textColor;
    const iconStart = EffectSettingsControl.middleFromEnd - EffectSettingsControl._iconSize / 2;
    const iconTop = EffectSettingsControl._middleFromTop - EffectSettingsControl._iconSize / 2;
    return Stack(
      children: [
        PositionedDirectional(
          top: iconTop,
          end: iconStart,
          child: Icon(
            AppIcons.tune,
            size: EffectSettingsControl._iconSize,
            fill: isOpen ? 1 : 0,
            color: iconColor,
          ),
        ),
        if (isChanged)
          PositionedDirectional(
            top: EffectSettingsControl._dotTop - EffectSettingsControl._dotRing,
            end: EffectSettingsControl._dotEnd - EffectSettingsControl._dotRing,
            child: Container(
              key: const ValueKey('effect-settings-dot'),
              width: EffectSettingsControl._dotSize + 2 * EffectSettingsControl._dotRing,
              height: EffectSettingsControl._dotSize + 2 * EffectSettingsControl._dotRing,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isOnFill ? colors.onPrimary : colors.primary,
                border: Border.all(
                  width: EffectSettingsControl._dotRing,
                  color: isOnFill ? colors.primary : colors.surface,
                  strokeAlign: BorderSide.strokeAlignInside,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The control's touch target, 48 square at the tile's top end. It has its own place for the screen
/// reader: "Lo-fi settings", or "Lo-fi settings, changed", expanded while open.
class EffectSettingsButton extends StatelessWidget {
  const EffectSettingsButton({
    super.key,
    required this.label,
    required this.isOpen,
    required this.onPressed,
  });

  final String label;
  final bool isOpen;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => PositionedDirectional(
    top: 0,
    end: 0,
    width: AppSizes.minTouchTarget,
    height: AppSizes.minTouchTarget,
    child: Semantics(
      container: true,
      button: true,
      expanded: isOpen,
      label: label,
      onTap: onPressed,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: onPressed,
      ),
    ),
  );
}
