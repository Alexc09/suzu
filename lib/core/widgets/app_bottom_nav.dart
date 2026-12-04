import 'package:flutter/material.dart';

import '../theme/app_dimensions.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';

/// One destination in [AppBottomNav].
@immutable
class AppNavItem {
  const AppNavItem({required this.icon, required this.label});

  final IconData icon;
  final String label;
}

/// The bottom navigation (spec §2): equal items, labels always shown, a 64 × 32 pill behind the
/// active icon that slides on the Bouncy spring. The active icon is filled (weight 500) in
/// `onSecondaryContainer` with a bold label. Sits on `surfaceContainer` above the gesture area.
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

  static const double _pillWidth = 64;
  static const double _pillHeight = 32;
  static const double _pillTop = 12;
  static const double _labelGap = 4;
  static const Duration _colorChange = Duration(milliseconds: 200);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isReduced = AppMotion.isReduced(context);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Material(
      color: colors.surfaceContainer,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.navBarHeight),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final itemWidth = constraints.maxWidth / items.length;
              return Stack(
                children: [
                  AnimatedPositionedDirectional(
                    duration: isReduced ? Duration.zero : AppMotion.bouncy.settleDuration,
                    curve: AppMotion.bouncy.curve,
                    top: _pillTop,
                    start: itemWidth * selectedIndex + (itemWidth - _pillWidth) / 2,
                    width: _pillWidth,
                    height: _pillHeight,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: colors.secondaryContainer,
                        borderRadius: AppRadii.pillRadius,
                      ),
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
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
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({required this.item, required this.isSelected, required this.onTap});

  final AppNavItem item;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final labelStyle = Theme.of(context).textTheme.labelMedium!.copyWith(
      color: isSelected ? colors.onSurface : colors.onSurfaceVariant,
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
          child: Padding(
            padding: const EdgeInsets.only(top: AppBottomNav._pillTop, bottom: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: AppBottomNav._pillHeight,
                  child: Center(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: isSelected ? 1 : 0),
                      duration: AppBottomNav._colorChange,
                      builder: (context, filled, _) => Icon(
                        item.icon,
                        fill: filled,
                        weight: isSelected ? 500 : 400,
                        color: Color.lerp(
                          colors.onSurfaceVariant,
                          colors.onSecondaryContainer,
                          filled,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppBottomNav._labelGap),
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
