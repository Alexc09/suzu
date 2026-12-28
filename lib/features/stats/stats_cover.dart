import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/song_cover.dart';
import '../../platform/artwork_cache.dart';
import 'stats_view_model.dart';

/// The cover of a song on Your stats, [size] dp wide.
class StatsCover extends ConsumerWidget {
  const StatsCover({
    super.key,
    required this.song,
    required this.size,
    required this.radius,
    this.artworkPx = largeArtworkPx,
  });

  /// For the Listening cards (the top song's cover is up to 290 dp) and the large photos.
  static const int largeArtworkPx = 768;

  /// For covers under about 80 dp.
  static const int smallArtworkPx = 256;

  final StatsSong song;
  final double size;
  final double radius;

  /// The size of the picture asked for.
  final int artworkPx;

  @override
  Widget build(BuildContext context, WidgetRef ref) => SongCover(
    art: CoverArt(
      seedKey: '${song.id}',
      title: song.title,
      artworkBytes: ref
          .watch(artworkProvider((mediaStoreId: song.mediaStoreId, sizePx: artworkPx)))
          .value,
    ),
    size: size,
    radius: radius,
  );
}
