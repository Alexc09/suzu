import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/artist_name.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_theme.dart';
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

  /// The design's sizes (`layoutCarousel`): the small item is 44 wide, the medium one 28 % of the
  /// row, the large one the rest; 8 between items and 16 at both ends.
  static const double _smallWidth = 44;
  static const double _mediumShare = 0.28;
  static const double _gap = AppSpacing.sm;
  static const double _endInset = AppSpacing.listSide;

  /// Large, medium and small item widths for a row [width] wide, gaps left out.
  static ({double large, double medium, double small}) itemWidths(double width) {
    final row = width - 2 * _endInset;
    final medium = (row * _mediumShare).roundToDouble();
    return (large: row - medium - _smallWidth - 2 * _gap, medium: medium, small: _smallWidth);
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: MediaQuery.orientationOf(context) == Orientation.landscape ? _landscapeHeight : _height,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final widths = itemWidths(constraints.maxWidth);
        // Each item gets 4 dp padding on both sides (8 between), and the row is inset 12 more,
        // so the first and last items sit 16 from the edges.
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: _endInset - _gap / 2),
          child: CarouselView.weighted(
            flexWeights: [
              for (final itemWidth in [widths.large, widths.medium, widths.small])
                (itemWidth + _gap).round(),
            ],
            itemSnapping: true,
            padding: const EdgeInsets.symmetric(horizontal: _gap / 2),
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(AppRadii.large)),
            ),
            onTap: onPlay,
            children: [
              for (final song in songs) _CarouselItem(song: song, textWidth: widths.large),
            ],
          ),
        );
      },
    ),
  );
}

class _CarouselItem extends ConsumerWidget {
  const _CarouselItem({required this.song, required this.textWidth});

  final HomeSong song;

  /// The text keeps the large item's width while the item shrinks, so it never re-wraps.
  final double textWidth;

  /// `.scrimtext`: the shade sits behind the text only, 40 above it, and ends at 78 %.
  static const double _shadeOpacity = 0.78;
  static const EdgeInsets _textPadding = EdgeInsets.fromLTRB(16, 40, 16, 14);
  static const double _artistOpacity = 0.88;

  /// `.ct` Figtree 650 16/20 and `.ca` 13/18, 2 below the title.
  static const double _titleSize = 16;
  static const double _titleLineHeight = 20;
  static const double _artistGap = 2;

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
              Positioned(
                left: 0,
                bottom: 0,
                width: textWidth,
                child: Opacity(
                  opacity: textOpacity,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withValues(alpha: _shadeOpacity),
                        ],
                      ),
                    ),
                    child: Padding(
                      padding: _textPadding,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            song.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleSmall?.copyWith(
                              fontSize: _titleSize,
                              height: _titleLineHeight / _titleSize,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: _artistGap),
                          Text(
                            artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            // Song row subtitle: 13/18.
                            style: context.appText.rowSubtitle.copyWith(
                              color: Colors.white.withValues(alpha: _artistOpacity),
                            ),
                          ),
                        ],
                      ),
                    ),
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
