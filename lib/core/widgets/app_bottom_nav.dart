import 'package:flutter/material.dart';

import '../glass/glass.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_theme.dart';

/// The bottom bar (design "Glass strip"): full width, 52 high above the gesture area, words only,
/// with a drop behind the picked word.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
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
  Widget build(BuildContext context) => GlassPane(
    kind: GlassKind.bottomBar,
    child: Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      child: GlassDropField(
        kind: GlassDropKind.bottomBar,
        child: Row(
          children: [
            for (final (index, label) in labels.indexed)
              Expanded(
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
  );
}

/// One word of the bottom bar or the landscape rail, inside a [GlassDropField].
class AppNavWord extends StatelessWidget {
  const AppNavWord({super.key, required this.label, required this.isSelected, required this.onTap});

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  static const double _fontSize = 15;
  static const double _lineHeight = 20;
  static const double _weight = 560;
  static const double _pickedWeight = 750;

  /// Grey can't stay readable over moving covers, so every word has nearly the full text colour.
  static const double _textShare = 0.88;
  static const double _edgeRoom = 4;
  static const Duration _colorChange = Duration(milliseconds: 200);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final weight = isSelected ? _pickedWeight : _weight;
    return Semantics(
      container: true,
      button: true,
      selected: isSelected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.navBarHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: _edgeRoom),
            child: Center(
              heightFactor: 1,
              child: GlassDropTarget(
                isPicked: isSelected,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: GlassDropSizes.tabHeight),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: GlassDropSizes.wordRoom),
                    child: Center(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: AnimatedDefaultTextStyle(
                          duration: _colorChange,
                          style: Theme.of(context).textTheme.labelLarge!.copyWith(
                            fontSize: _fontSize,
                            height: _lineHeight / _fontSize,
                            fontWeight: FontWeight(weight.round()),
                            fontVariations: [FontVariation.weight(weight)],
                            color: isSelected
                                ? colors.onSurface
                                : Color.lerp(colors.onSurfaceVariant, colors.onSurface, _textShare),
                          ),
                          child: Text(label, maxLines: 1),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
