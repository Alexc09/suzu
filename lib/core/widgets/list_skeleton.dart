import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';

/// Placeholder song rows while a list loads (the prototype has none; spec §9.10 asks for one).
/// Grey blocks in the song-row layout with a gentle shimmer that stops under "Remove animations".
/// Announced once as "Loading".
class ListSkeleton extends StatefulWidget {
  const ListSkeleton({super.key, this.rowCount = 6});

  final int rowCount;

  @override
  State<ListSkeleton> createState() => _ListSkeletonState();
}

class _ListSkeletonState extends State<ListSkeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _shimmer = AnimationController(
    vsync: this,
    duration: AppMotion.shimmer,
  );

  static const double _dimOpacity = 0.55;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.isReduced(context)) {
      _shimmer.stop();
      _shimmer.value = 1;
    } else if (!_shimmer.isAnimating) {
      _shimmer.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _shimmer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final blockColor = context.colors.surfaceContainerHigh;
    return Semantics(
      label: AppLocalizations.of(context).loading,
      excludeSemantics: true,
      child: FadeTransition(
        opacity: Tween<double>(begin: _dimOpacity, end: 1).animate(_shimmer),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < widget.rowCount; i++) _SkeletonRow(color: blockColor, index: i),
          ],
        ),
      ),
    );
  }
}

class _SkeletonRow extends StatelessWidget {
  const _SkeletonRow({required this.color, required this.index});

  final Color color;
  final int index;

  // Title bars vary in length so the rows don't look stamped out.
  static const _titleWidthFractions = [0.72, 0.55, 0.8, 0.62];

  @override
  Widget build(BuildContext context) {
    final titleFraction = _titleWidthFractions[index % _titleWidthFractions.length];
    return SizedBox(
      height: AppSizes.songRowMinHeight,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.listSide,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            _Block(
              color: color,
              width: AppSizes.rowCover,
              height: AppSizes.rowCover,
              radius: AppRadii.cover,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FractionallySizedBox(
                    widthFactor: titleFraction,
                    child: _Block(color: color, height: 14, radius: 4),
                  ),
                  const SizedBox(height: 8),
                  FractionallySizedBox(
                    widthFactor: titleFraction * 0.6,
                    child: _Block(color: color, height: 12, radius: 4),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({required this.color, required this.height, required this.radius, this.width});

  final Color color;
  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(radius)),
  );
}
