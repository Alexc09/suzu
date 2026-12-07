import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../now_playing_cover.dart';
import '../now_playing_view_model.dart';
import 'cover_flight.dart';

/// The cover while it flies, over the whole page (design `.flight`). It shows the current song,
/// also when that changed while Now playing was open.
class FlyingCover extends ConsumerWidget {
  const FlyingCover({super.key, required this.flight, required this.animation});

  final CoverFlight flight;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final songId = ref.watch(nowPlayingSongIdProvider);
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final spot = flight.isFlying ? flight.spot : null;
        if (spot == null || songId == null) return const SizedBox.shrink();
        // Drawn at the big cover's size and scaled, so its picture is decoded once.
        final size = flight.big.drawnSize ?? spot.rect.width;
        return Positioned.fromRect(
          rect: spot.rect,
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(spot.radius),
                  boxShadow: context.appColors.shadows,
                ),
                // For the default cover's letter: there is no page around it.
                child: Material(
                  type: MaterialType.transparency,
                  child: FittedBox(
                    child: NowPlayingCover(
                      songId: songId,
                      size: size,
                      radius: spot.radius * size / spot.rect.width,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
