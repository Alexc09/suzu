import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// The ground of what opens in place in "EQ & FX": an effect's settings, the save step and a name
/// field in the list of Your sounds.
class FormBox extends StatelessWidget {
  const FormBox({super.key, required this.child});

  final Widget child;

  static const double radius = 20;
  static const double _outlineOpacity = 0.45;
  static const double _groundShare = 0.05;

  /// A touch of the text colour over the cards' colour.
  static Color groundOf(BuildContext context) => Color.alphaBlend(
    context.colors.onSurface.withValues(alpha: _groundShare),
    context.colors.surfaceContainer,
  );

  static Color lineOf(BuildContext context) =>
      context.colors.outline.withValues(alpha: _outlineOpacity);

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: groundOf(context),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: lineOf(context)),
    ),
    child: child,
  );
}
