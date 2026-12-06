import 'package:flutter/material.dart';

import '../theme/app_dimensions.dart';
import '../theme/app_theme.dart';
import 'app_bottom_nav.dart';

/// The landscape twin of [AppBottomNav] (review R1-D08: in landscape the bottom navigation,
/// mini player and top bar left room for about one row). The same items down the start side,
/// labels always shown, the same pill behind the active icon and the same colours.
class AppNavRail extends StatelessWidget {
  const AppNavRail({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<AppNavItem> items;
  final int selectedIndex;

  /// Called for every tap, also on the current item (the shell scrolls it to the top).
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: colors.surfaceContainer,
      child: SafeArea(
        left: false,
        right: false,
        bottom: false,
        child: NavigationRail(
          minWidth: AppSizes.navRailWidth,
          backgroundColor: Colors.transparent,
          scrollable: true,
          groupAlignment: -1,
          labelType: NavigationRailLabelType.all,
          indicatorColor: colors.secondaryContainer,
          selectedIndex: selectedIndex,
          onDestinationSelected: onSelected,
          selectedIconTheme: IconThemeData(color: colors.onSecondaryContainer, fill: 1),
          unselectedIconTheme: IconThemeData(color: colors.onSurfaceVariant),
          selectedLabelTextStyle: textTheme.labelMedium?.copyWith(
            color: colors.onSurface,
            fontWeight: FontWeight.w700,
          ),
          unselectedLabelTextStyle: textTheme.labelMedium?.copyWith(
            color: colors.onSurfaceVariant,
            fontWeight: FontWeight.w500,
          ),
          destinations: [
            for (final item in items)
              NavigationRailDestination(icon: Icon(item.icon), label: Text(item.label)),
          ],
        ),
      ),
    );
  }
}
