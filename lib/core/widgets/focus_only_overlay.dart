import 'package:flutter/material.dart';

/// The overlay of a control that shows nothing on a press: only a keyboard's focus still shows.
WidgetStateProperty<Color?> focusOnlyOverlay(BuildContext context) {
  final focusColor = Theme.of(context).focusColor;
  return WidgetStateProperty.resolveWith(
    (states) => states.contains(WidgetState.focused) && !states.contains(WidgetState.pressed)
        ? focusColor
        : Colors.transparent,
  );
}
