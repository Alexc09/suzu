import 'package:flutter/material.dart';

import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import 'sound_styles.dart';

/// A point on the Advanced graph: round and solid, 16, or 22 with a soft ring when picked. The
/// graph itself takes the touches; this draws the point and gives TalkBack a 44 dp target.
class EqPointDot extends StatelessWidget {
  const EqPointDot({
    super.key,
    required this.center,
    required this.label,
    required this.isEqOn,
    required this.isSelected,
    required this.isRemoving,
    required this.isDragging,
    required this.onTap,
    required this.onIncrease,
    required this.onDecrease,
  });

  static const double _touchSize = 44;
  static const double _size = 16;
  static const double _selectedSize = 22;
  static const double _removingSize = 14;
  static const double _removingOpacity = 0.7;
  static const double _offOpacity = 0.5;

  /// An edge in card colour, and for the picked point a soft ring around it.
  static const double _edge = 3;
  static const double _ring = 10;
  static const double _ringOpacity = 0.22;
  static const BoxShadow _shadow = BoxShadow(
    color: Color(0x40000000),
    offset: Offset(0, 1),
    blurRadius: 3,
  );
  static const Duration _birth = Duration(milliseconds: 520);

  final Offset center;
  final String label;
  final bool isEqOn;
  final bool isSelected;

  /// Dragged off the graph: it goes on release.
  final bool isRemoving;

  /// A finger is on the graph: the points follow it at once.
  final bool isDragging;
  final VoidCallback onTap;
  final VoidCallback onIncrease;
  final VoidCallback onDecrease;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isReduced = AppMotion.isReduced(context);
    final line = isEqOn ? SoundAccentScope.of(context) : colors.onSurfaceVariant;
    final size = isRemoving
        ? _removingSize
        : isSelected
        ? _selectedSize
        : _size;
    return AnimatedPositioned(
      duration: isReduced || isDragging ? Duration.zero : AppMotion.standard.settleDuration,
      curve: AppMotion.standard.curve,
      left: center.dx - _touchSize / 2,
      top: center.dy - _touchSize / 2,
      width: _touchSize,
      height: _touchSize,
      child: Semantics(
        label: label,
        selected: isSelected,
        onTap: onTap,
        onIncrease: onIncrease,
        onDecrease: onDecrease,
        child: IgnorePointer(
          child: Opacity(
            opacity: isEqOn ? 1 : _offOpacity,
            child: Center(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: isReduced ? 1 : 0, end: 1),
                duration: _birth,
                curve: AppMotion.bouncy.curve,
                builder: (context, scale, dot) => Transform.scale(scale: scale, child: dot),
                child: AnimatedContainer(
                  duration: isReduced ? Duration.zero : AppMotion.bouncy.settleDuration,
                  curve: AppMotion.bouncy.curve,
                  width: size,
                  height: size,
                  // The size may swing past its end; a shadow must not, or its blur falls below zero.
                  child: AnimatedContainer(
                    duration: isReduced ? Duration.zero : AppMotion.bouncy.settleDuration,
                    curve: Curves.easeOutCubic,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isRemoving ? colors.error.withValues(alpha: _removingOpacity) : line,
                      boxShadow: [
                        if (isSelected && !isRemoving)
                          BoxShadow(
                            color: line.withValues(alpha: _ringOpacity),
                            spreadRadius: _ring,
                          )
                        else
                          _shadow,
                        BoxShadow(color: colors.surfaceContainer, spreadRadius: _edge),
                      ],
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
