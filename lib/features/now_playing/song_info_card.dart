import 'package:flutter/material.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_theme.dart';

/// The `surface` card around the rating and around the rows of Song info (design `.info`).
class SongInfoCard extends StatelessWidget {
  const SongInfoCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(color: context.colors.surface, borderRadius: AppRadii.cardRadius),
    child: child,
  );
}
