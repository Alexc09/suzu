import 'package:flutter/material.dart';

import '../theme/app_icons.dart';
import 'shuffle_choice.dart';

/// The shuffle icon for [kind]: "Shuffle by similarity" adds a small filled `auto_awesome`
/// badge at the top right (design 2026-12-05, `.shf-badge`).
class ShuffleKindIcon extends StatelessWidget {
  const ShuffleKindIcon({
    super.key,
    required this.kind,
    this.color,
    this.size = 24,
    this.isInTile = false,
  });

  final ShuffleKind kind;

  /// Null takes the colour of the [IconTheme].
  final Color? color;
  final double size;

  /// The badge stays inside an option row's icon tile.
  final bool isInTile;

  static const double _badgeSize = 13;

  /// How far the badge sits outside the icon's top right corner (CSS right -7, top -6).
  static const Offset _badgeOverhang = Offset(7, 6);

  /// 3 from the top and the end of the 40 tile.
  static const Offset _tileBadgeOverhang = Offset(5, 5);

  @override
  Widget build(BuildContext context) {
    final icon = Icon(
      kind == ShuffleKind.off ? AppIcons.formatListNumbered : AppIcons.shuffle,
      size: size,
      color: color,
    );
    if (kind != ShuffleKind.similarity) return icon;
    final overhang = isInTile ? _tileBadgeOverhang : _badgeOverhang;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        icon,
        Positioned(
          right: -overhang.dx,
          top: -overhang.dy,
          child: Icon(AppIcons.autoAwesome, size: _badgeSize, fill: 1, color: color),
        ),
      ],
    );
  }
}
