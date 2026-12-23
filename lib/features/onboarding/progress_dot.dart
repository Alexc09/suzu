import 'package:flutter/material.dart';
import 'package:music_player/core/theme/app_motion.dart';
import 'package:music_player/core/theme/app_theme.dart';

/// One dot of a row of pages: the current one is a wide pill, done ones are tinted (prototype
/// `.ob-dots i`).
class ProgressDot extends StatelessWidget {
  const ProgressDot({super.key, required this.isCurrent, required this.isDone});

  final bool isCurrent;
  final bool isDone;

  static const double _size = 8;
  static const double _currentWidth = 24;
  static const double _doneTint = 0.55;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final spring = AppMotion.standard;
    return AnimatedContainer(
      duration: AppMotion.isReduced(context) ? Duration.zero : spring.settleDuration,
      curve: spring.curve,
      width: isCurrent ? _currentWidth : _size,
      height: _size,
      decoration: BoxDecoration(
        color: isCurrent
            ? colors.primary
            : isDone
            ? Color.lerp(colors.outlineVariant, colors.primary, _doneTint)
            : colors.outlineVariant,
        borderRadius: BorderRadius.circular(_size / 2),
      ),
    );
  }
}
