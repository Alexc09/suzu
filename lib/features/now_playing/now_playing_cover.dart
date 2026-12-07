import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/cover_flight/cover_place.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/song_cover.dart';
import 'now_playing_view_model.dart';
import 'opening/opening_part.dart';

/// The song's cover at [size]. The mini player's small picture of it shows until the big one is
/// there.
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
    final details = ref.watch(nowPlayingSongProvider(songId)).value;
    final mini = ref.watch(miniCoverPlaceProvider);
    final miniArt = mini.art;
    final miniSize = mini.drawnSize;
    final hasSmallPicture =
        miniArt != null &&
        miniSize != null &&
        miniArt.seedKey == '$songId' &&
        (details == null || details.artwork != null);
    return SizedBox.square(
      dimension: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (hasSmallPicture)
            FittedBox(
              child: SongCover(art: miniArt, size: miniSize, radius: radius * miniSize / size),
            ),
          if (details != null || !hasSmallPicture)
            SongCover(
              key: const ValueKey('big picture'),
              art: CoverArt(
                seedKey: '$songId',
                title: details?.song.title ?? '',
                artworkBytes: details?.artwork,
              ),
              size: size,
              radius: radius,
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
