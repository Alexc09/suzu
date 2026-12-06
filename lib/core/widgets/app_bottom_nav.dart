import 'package:flutter/material.dart';

import '../theme/app_dimensions.dart';
import '../theme/app_theme.dart';

/// One destination in [AppBottomNav].
@immutable
class AppNavItem {
  const AppNavItem({required this.icon, required this.label});

  final IconData icon;
  final String label;
}

/// The bottom navigation, "Flat" look (user's pick 2026-12-06; design tonal-navbar.css): page
/// colour with a 1 dp hairline on top (outline 70%), equal items, labels always shown, no pill.
/// Icons are 27 dp outlines (weight 300) in a 48 × 30 box, 3 above the 12/16 label; the picked
/// tab's icon (weight 400) and bold label are `primary`, the others muted. Sits above the gesture
/// area.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<AppNavItem> items;
  final int selectedIndex;

  /// Called for every tap, also on the current item (the shell scrolls it to the top).
  final ValueChanged<int> onSelected;

  static const double _hairline = 1;
  static const double _hairlineAlpha = 0.7;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Material(
      color: colors.surface,
      shape: Border(
        top: BorderSide(
          color: colors.outline.withValues(alpha: _hairlineAlpha),
          width: _hairline,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: _NavButton(
                  item: items[i],
                  isSelected: i == selectedIndex,
                  onTap: () => onSelected(i),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// One Flat item: the icon box and label centred in an 80 high (at least) tap area.
class _NavButton extends StatelessWidget {
  const _NavButton({required this.item, required this.isSelected, required this.onTap});

  final AppNavItem item;
  final bool isSelected;
  final VoidCallback onTap;

  static const double _iconBoxWidth = 48;
  static const double _iconBoxHeight = 30;
  static const double _iconSize = 27;
  static const double _iconWeight = 300;
  static const double _pickedIconWeight = 400;
  static const double _labelGap = 3;
  static const double _edgeRoom = 4;
  static const Duration _colorChange = Duration(milliseconds: 200);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = isSelected ? colors.primary : colors.onSurfaceVariant;
    final labelStyle = Theme.of(context).textTheme.labelMedium!.copyWith(
      color: color,
      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
    );
    return Semantics(
      container: true,
      button: true,
      selected: isSelected,
      label: item.label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.navBarHeight),
          // Keeps large text off the edges; at normal size the content is centred (icon box
          // top 15.5, design `.nav-item` centred column).
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: _edgeRoom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: _iconBoxWidth,
                  height: _iconBoxHeight,
                  child: Center(
                    child: TweenAnimationBuilder<Color?>(
                      tween: ColorTween(end: color),
                      duration: _colorChange,
                      builder: (context, animated, _) => Icon(
                        item.icon,
                        size: _iconSize,
                        fill: 0,
                        weight: isSelected ? _pickedIconWeight : _iconWeight,
                        color: animated,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: _labelGap),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(item.label, maxLines: 1, style: labelStyle),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
