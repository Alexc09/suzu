import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/cover_flight/cover_place.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/song_cover.dart';
import 'opening/opening_part.dart';
import 'shown_song.dart';

/// The song's cover at [size]. Until it is there, the cover of the song before it stays; when the page
/// has just opened, the mini player's small picture shows.
class NowPlayingCover extends ConsumerWidget {
  const NowPlayingCover({
    super.key,
    required this.songId,
    required this.size,
    required this.radius,
  });

  final int songId;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final art = ref.watch(shownCoverProvider);
    final mini = ref.watch(miniCoverPlaceProvider);
    final miniArt = mini.art;
    final miniSize = mini.drawnSize;
    final hasSmallPicture =
        miniArt != null &&
        miniSize != null &&
        miniArt.seedKey == '$songId' &&
        (art == null || art.seedKey == '$songId' && art.artworkBytes != null);
    return SizedBox.square(
      dimension: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (hasSmallPicture)
            FittedBox(
              child: SongCover(art: miniArt, size: miniSize, radius: radius * miniSize / size),
            ),
          if (art != null)
            SongCover(key: const ValueKey('big picture'), art: art, size: size, radius: radius)
          else if (!hasSmallPicture)
            DecoratedBox(
              decoration: BoxDecoration(
                color: context.colors.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(radius),
              ),
            ),
        ],
      ),
    );
  }
}

/// The big square cover, as big as its room.
class NowPlayingBigCover extends StatelessWidget {
  const NowPlayingBigCover({super.key, required this.songId});

  final int songId;

  @override
  Widget build(BuildContext context) => BigCoverPlace(
    radius: AppRadii.large,
    child: LayoutBuilder(
      builder: (context, constraints) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadii.large),
          boxShadow: context.appColors.shadows,
        ),
        child: NowPlayingCover(
          songId: songId,
          size: constraints.biggest.shortestSide,
          radius: AppRadii.large,
        ),
      ),
    ),
  );
}
