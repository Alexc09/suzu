import 'package:flutter/material.dart';

import '../glass/glass.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_theme.dart';

/// One button of a [GlassTopButtons].
@immutable
class TopButton {
  const TopButton({required this.icon, required this.tooltip, required this.onPressed, this.isOn});

  final IconData icon;
  final String tooltip;

  /// Gets the button's own context, so a menu can grow out of it.
  final ValueChanged<BuildContext> onPressed;

  /// For a button that turns something on and off: whether it is on. Null for all others.
  final bool? isOn;
}

/// The glass buttons of a top bar: a 44 circle for one, a 44 high capsule around several. They
/// look 44 and can be touched in 48, so this is a little larger than the glass ([touchMargin]).
class GlassTopButtons extends StatefulWidget {
  const GlassTopButtons({super.key, required this.buttons});

  final List<TopButton> buttons;

  static const double size = 44;

  /// How far the touch area reaches past the glass, at the top, the bottom and both ends.
  static double touchMargin(int count) => count == 1 ? _verticalMargin : 2 * _verticalMargin;

  static const double _verticalMargin = (AppSizes.minTouchTarget - size) / 2;

  @override
  State<GlassTopButtons> createState() => _GlassTopButtonsState();
}

class _GlassTopButtonsState extends State<GlassTopButtons> {
  /// The boxes the icons lie in, which menus grow out of.
  final Map<int, GlobalKey> _boxes = {};
  int? _pressed;

  static const double _pressedOpacity = 0.1;
  static const double _onOpacity = 0.16;

  GlobalKey _box(int index) => _boxes[index] ??= GlobalKey();

  void _press(int? index) => setState(() => _pressed = index);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final buttons = widget.buttons;
    final sideMargin = GlassTopButtons.touchMargin(buttons.length);
    return Stack(
      children: [
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: sideMargin,
            vertical: GlassTopButtons._verticalMargin,
          ),
          child: GlassPane(
            kind: GlassKind.topButton,
            child: ExcludeSemantics(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final (index, button) in buttons.indexed)
                    Container(
                      key: _box(index),
                      width: GlassTopButtons.size,
                      height: GlassTopButtons.size,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _pressed == index
                            ? colors.onSurface.withValues(alpha: _pressedOpacity)
                            : colors.primary.withValues(
                                alpha: button.isOn ?? false ? _onOpacity : 0,
                              ),
                      ),
                      child: Icon(
                        button.icon,
                        color: button.isOn ?? false ? colors.primary : colors.onSurface,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: Row(
            children: [
              for (final (index, button) in buttons.indexed)
                SizedBox(
                  width:
                      GlassTopButtons.size +
                      (index == 0 ? sideMargin : 0) +
                      (index == buttons.length - 1 ? sideMargin : 0),
                  child: _touchArea(index, button),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _touchArea(int index, TopButton button) => Tooltip(
    message: button.tooltip,
    excludeFromSemantics: true,
    child: Semantics(
      button: true,
      label: button.tooltip,
      enabled: true,
      toggled: button.isOn,
      // No ink: what is painted over the glass from outside would show up in its own blur.
      child: InkResponse(
        onTap: () => button.onPressed(_box(index).currentContext!),
        onHighlightChanged: (isPressed) => _press(isPressed ? index : null),
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
        containedInkWell: true,
        customBorder: const StadiumBorder(),
        child: const SizedBox.expand(),
      ),
    ),
  );
}
