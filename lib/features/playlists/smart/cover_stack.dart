import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/song_cover.dart';
import '../../../data/queries/library_song.dart';
import '../../../platform/artwork_cache.dart';

/// Sizes of a stack of two covers: the first at the top left, the second [offset] right and
/// down, each with a [ring] in the background colour (design `.mix-stack` and `.pl-stack`).
@immutable
class CoverStackSizes {
  const CoverStackSizes({
    required this.box,
    required this.cover,
    required this.radius,
    required this.offset,
    this.singleCover,
    this.singleRadius,
  });

  /// A playlist row (`tonal-export.css` `.pl-stack`): 52 box, covers 42 r10, second at +10/+10;
  /// one cover alone is 52 r12.
  static const CoverStackSizes playlistRow = CoverStackSizes(
    box: 52,
    cover: 42,
    radius: 10,
    offset: 10,
    singleCover: 52,
    singleRadius: 12,
  );

  /// A smart playlist card (`tonal-app.css` `.mix-stack`): 60 box, covers 44 r10, second at
  /// +16/+16.
  static const CoverStackSizes smartCard = CoverStackSizes(
    box: 60,
    cover: 44,
    radius: 10,
    offset: 16,
  );

  final double box;
  final double cover;
  final double radius;
  final double offset;

  /// Size and radius of a cover shown alone; null keeps [cover] at the top left.
  final double? singleCover;
  final double? singleRadius;

  static const double ring = 2;
}

/// Up to two covers of [songs], songs with artwork first (the design's stack order). Looks at
/// the artwork of the first [_candidateCount] songs only, so a long playlist costs a few covers.
class CoverStack extends ConsumerWidget {
  const CoverStack({super.key, required this.songs, required this.sizes, required this.ringColor});

  final List<LibrarySong> songs;
  final CoverStackSizes sizes;
  final Color ringColor;

  static const int _candidateCount = 6;
  static const int _shownCount = 2;
  static const int _artworkPx = 144;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final candidates = [
      for (final song in songs.take(_candidateCount))
        (
          song: song,
          bytes: ref
              .watch(artworkProvider((mediaStoreId: song.mediaStoreId, sizePx: _artworkPx)))
              .value,
        ),
    ];
    final shown = [
      ...candidates.where((c) => c.bytes != null),
      ...candidates.where((c) => c.bytes == null),
    ].take(_shownCount).toList();
    CoverArt art(int index) => CoverArt(
      seedKey: '${shown[index].song.id}',
      title: shown[index].song.title,
      artworkBytes: shown[index].bytes,
    );

    final single = sizes.singleCover;
    if (shown.length == 1 && single != null) {
      return SongCover(art: art(0), size: single, radius: sizes.singleRadius ?? sizes.radius);
    }
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: sizes.box,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            for (var i = 0; i < shown.length; i++)
              Positioned(
                left: i * sizes.offset - CoverStackSizes.ring,
                top: i * sizes.offset - CoverStackSizes.ring,
                child: Container(
                  padding: const EdgeInsets.all(CoverStackSizes.ring),
                  decoration: BoxDecoration(
                    color: ringColor,
                    borderRadius: BorderRadius.circular(sizes.radius + CoverStackSizes.ring),
                  ),
                  child: SongCover(art: art(i), size: sizes.cover, radius: sizes.radius),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
