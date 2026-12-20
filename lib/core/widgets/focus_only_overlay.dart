import 'package:flutter/material.dart';

/// The overlay of a control that shows nothing on a press: only a keyboard's focus still shows, and
/// [hover] under a mouse.
WidgetStateProperty<Color?> focusOnlyOverlay(
  BuildContext context, {
  Color hover = Colors.transparent,
}) {
  final focusColor = Theme.of(context).focusColor;
  return WidgetStateProperty.resolveWith(
    (states) => switch (states) {
      _ when states.contains(WidgetState.pressed) => Colors.transparent,
      _ when states.contains(WidgetState.focused) => focusColor,
      _ when states.contains(WidgetState.hovered) => hover,
      _ => Colors.transparent,
    },
  );
}
