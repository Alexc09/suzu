import 'package:flutter/material.dart';

import '../glass/glass.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_theme.dart';
import 'app_bottom_nav.dart';

/// The landscape twin of [AppBottomNav] (review R1-D08: in landscape the bars left room for about
/// one row): the same words down the start side, with the same drop. The design draws no landscape.
/// It stands beside the pages, not over them, so it is page colour and not glass.
class AppNavRail extends StatelessWidget {
  const AppNavRail({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<String> labels;
  final int selectedIndex;

  /// Called for every tap, also on the current item (the shell scrolls it to the top).
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.surface,
    child: SafeArea(
      left: false,
      right: false,
      bottom: false,
      child: SizedBox(
        width: AppSizes.navRailWidth,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: NavWordsTextSize(
            labels: labels,
            wordWidth: AppSizes.navRailWidth,
            child: Column(
              children: [
                // A drop of its own for each word: the bar's drop only travels sideways.
                for (final (index, label) in labels.indexed)
                  GlassDropField(
                    kind: GlassDropKind.bottomBar,
                    child: AppNavWord(
                      label: label,
                      isSelected: index == selectedIndex,
                      onTap: () => onSelected(index),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
