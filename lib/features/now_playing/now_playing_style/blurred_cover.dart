import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../../core/theme/blurred_cover_colors.dart';
import '../../../core/widgets/song_cover.dart';

/// The blurred cover behind the Blurred cover style, filling its parent.
class BlurredCoverBackground extends StatelessWidget {
  const BlurredCoverBackground({super.key, required this.art});

  final CoverArt art;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: BlurredCoverColors.base,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final side = constraints.biggest.longestSide * (1 + 2 * BlurredCoverColors.overscan);
        return Stack(
          fit: StackFit.expand,
          children: [
            ClipRect(
              child: OverflowBox(
                maxWidth: side,
                maxHeight: side,
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(
                    sigmaX: BlurredCoverColors.blurSigma,
                    sigmaY: BlurredCoverColors.blurSigma,
                  ),
                  child: SongCover(art: art, size: side, radius: 0),
                ),
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: BlurredCoverColors.scrim,
                  stops: BlurredCoverColors.scrimStops,
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}
