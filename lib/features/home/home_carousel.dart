import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/artist_name.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/widgets/song_cover.dart';
import '../../platform/artwork_cache.dart';
import 'home_state.dart';
import 'home_view_model.dart';

/// "Recently played" (spec §2 "Recently played carousel"): a multi-browse carousel, one large,
/// one medium and one small item, title and artist over a dark gradient. Tapping an item plays
/// it with the row as the queue.
class HomeCarousel extends StatelessWidget {
  const HomeCarousel({super.key, required this.songs, required this.onPlay});

  final List<HomeSong> songs;
  final void Function(int index) onPlay;

  static const double _height = 220;

  /// Landscape: lower, so the whole row shows above the mini player (review R1-D08).
  static const double _landscapeHeight = 160;

  /// Large, medium and small item. The small item stays at least 48 dp wide at 412 dp so it is
  /// still a fair touch target.
  static const List<int> _flexWeights = [6, 3, 2];

  @override
  Widget build(BuildContext context) => SizedBox(
    height: MediaQuery.orientationOf(context) == Orientation.landscape ? _landscapeHeight : _height,
    child: CarouselView.weighted(
      flexWeights: _flexWeights,
      itemSnapping: true,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(AppRadii.large)),
      ),
      onTap: onPlay,
      children: [for (final song in songs) _CarouselItem(song: song)],
    ),
  );
}

class _CarouselItem extends ConsumerWidget {
  const _CarouselItem({required this.song});

  final HomeSong song;

  static const double _shadeOpacity = 0.62;

  /// Below this width the text is hidden; it fades in over the next
  /// [_textFadeWidth] dp.
  static const double _textHiddenBelowWidth = 120;
  static const double _textFadeWidth = 80;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final artist = shownArtist(song.artist, l10n.unknownArtist);
    return Semantics(
      label: l10n.homePlaySong(song.title),
      button: true,
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Text fades out as the item shrinks to the small size.
          final textOpacity = ((constraints.maxWidth - _textHiddenBelowWidth) / _textFadeWidth)
              .clamp(0.0, 1.0);
          return Stack(
            fit: StackFit.expand,
            children: [
              OverflowBox(
                maxWidth: double.infinity,
                child: SongCover(
                  art: CoverArt(
                    seedKey: '${song.id}',
                    title: song.title,
                    artworkBytes: ref
                        .watch(
                          artworkProvider((mediaStoreId: song.mediaStoreId, sizePx: homeArtworkPx)),
                        )
                        .value,
                  ),
                  size: constraints.maxHeight,
                  radius: 0,
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.45, 1],
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: _shadeOpacity),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 14,
                child: Opacity(
                  opacity: textOpacity,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        song.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall?.copyWith(color: Colors.white),
                      ),
                      Text(
                        artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
