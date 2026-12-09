import 'package:flutter/material.dart';

import '../../core/theme/app_dimensions.dart';
import 'cover_swap.dart';
import 'now_playing_cover.dart';
import 'now_playing_gaps.dart';
import 'opening/opening_part.dart';
import 'snack_bar_place.dart';

/// The small cover beside the title, where the big one flies to. It is drawn at about the big
/// cover's size and scaled down, so it is sharp while it flies and needs no new decoding.
class PaneModeCover extends StatelessWidget {
  const PaneModeCover({
    super.key,
    required this.songId,
    required this.swap,
    this.size = 64,
    this.radius = AppRadii.cover,
  });

  final int songId;
  final CoverSwap swap;
  final double size;
  final double radius;

  /// `.player.lyrmode .np-cover-wrap { padding: 4px 0 4px 4px }`.
  static const EdgeInsetsDirectional padding = EdgeInsetsDirectional.fromSTEB(
    AppSpacing.xs,
    AppSpacing.xs,
    0,
    AppSpacing.xs,
  );

  @override
  Widget build(BuildContext context) {
    final drawnSize =
        MediaQuery.sizeOf(context).shortestSide -
        2 * (NowPlayingGaps.pageSide + NowPlayingGaps.coverSide);
    return swap.cover(
      RectReporter(
        onRect: (rect) => swap.coverRect = rect,
        child: BigCoverPlace(
          radius: radius,
          drawnSize: drawnSize,
          child: SizedBox.square(
            dimension: size,
            child: FittedBox(
              child: NowPlayingCover(
                songId: songId,
                size: drawnSize,
                radius: radius * drawnSize / size,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
