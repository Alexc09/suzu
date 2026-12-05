import 'package:flutter/material.dart';

import '../theme/app_icons.dart';
import 'shuffle_choice.dart';

/// The shuffle icon for [kind]: "Shuffle by similarity" adds a small filled `auto_awesome`
/// badge at the top right (design 2026-12-05, `.shf-badge`).
class ShuffleKindIcon extends StatelessWidget {
  const ShuffleKindIcon({
    super.key,
    required this.kind,
    required this.color,
    this.badgeColor,
    this.size = 24,
  });

  final ShuffleKind kind;
  final Color color;

  /// The badge's colour; [color] when null.
  final Color? badgeColor;
  final double size;

  static const double _badgeSize = 13;

  /// How far the badge sits outside the icon's top right corner (CSS right -7, top -6).
  static const Offset _badgeOverhang = Offset(7, 6);

  @override
  Widget build(BuildContext context) {
    final icon = Icon(
      kind == ShuffleKind.off ? AppIcons.formatListNumbered : AppIcons.shuffle,
      size: size,
      color: color,
    );
    if (kind != ShuffleKind.similarity) return icon;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        icon,
        Positioned(
          right: -_badgeOverhang.dx,
          top: -_badgeOverhang.dy,
          child: Icon(
            AppIcons.autoAwesome,
            size: _badgeSize,
            fill: 1,
            color: badgeColor ?? color,
          ),
        ),
      ],
    );
  }
}
