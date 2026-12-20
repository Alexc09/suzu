import 'package:flutter/material.dart';

import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_theme.dart';

/// "Your sounds", "Ready-made", "Speed and pitch", "Effects".
class EffectsHeading extends StatelessWidget {
  const EffectsHeading(this.text, {super.key, this.top = AppSpacing.md, required this.bottom});

  final String text;
  final double top;
  final double bottom;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(AppSpacing.textSide, top, AppSpacing.textSide, bottom),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: context.appText.groupLabel.copyWith(color: context.colors.primary, height: 1),
      ),
    ),
  );
}
