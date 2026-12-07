import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'glass_top_buttons.dart';
import 'pill_button.dart';

/// The button that ends a page's mode.
typedef TopBarDone = ({String label, VoidCallback onPressed});

/// Search and ⋮ turn into Done, and back.
const Duration _swap = Duration(milliseconds: 180);

/// The top bar's usual buttons: they fade out in their place while Done shows.
class TopBarSwapped extends StatelessWidget {
  const TopBarSwapped({super.key, required this.isShown, required this.child});

  final bool isShown;
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: !isShown,
    child: ExcludeFocus(
      excluding: !isShown,
      child: ExcludeSemantics(
        excluding: !isShown,
        child: AnimatedOpacity(opacity: isShown ? 1 : 0, duration: _swap, child: child),
      ),
    ),
  );
}

class TopBarDoneSlot extends StatelessWidget {
  const TopBarDoneSlot({super.key, required this.done});

  final TopBarDone? done;

  /// The button is 44 high and can be touched in 48.
  static const EdgeInsets _touchMargin = EdgeInsets.symmetric(vertical: 2);

  @override
  Widget build(BuildContext context) {
    final done = this.done;
    return AnimatedSwitcher(
      duration: _swap,
      child: done == null
          ? const SizedBox.shrink()
          : Center(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Padding(
                      padding: _touchMargin,
                      child: DecoratedBox(
                        decoration: ShapeDecoration(
                          shape: const StadiumBorder(),
                          shadows: context.appColors.shadows,
                        ),
                      ),
                    ),
                  ),
                  PillButton(
                    label: done.label,
                    onPressed: done.onPressed,
                    height: GlassTopButtons.size,
                  ),
                ],
              ),
            ),
    );
  }
}
