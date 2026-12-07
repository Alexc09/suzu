import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/shuffle/list_source.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/song_cover.dart';
import '../../platform/artwork_cache.dart';
import 'stats_card.dart';
import 'stats_column_chart.dart';
import 'stats_seams.dart';
import 'stats_view_model.dart';

/// Cover size asked for the Listening cards (the top song's is up to 290 dp).
const int _artworkPx = 768;

class _StatsCover extends ConsumerWidget {
  const _StatsCover({required this.song, required this.size, required this.radius});

  final StatsSong song;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) => SongCover(
    art: CoverArt(
      seedKey: '${song.id}',
      title: song.title,
      artworkBytes: ref
          .watch(artworkProvider((mediaStoreId: song.mediaStoreId, sizePx: _artworkPx)))
          .value,
    ),
    size: size,
    radius: radius,
  );
}

/// The top song's cover with a play button. A tap plays the most played songs from this one.
class TopSongPicture extends ConsumerWidget {
  const TopSongPicture({super.key, required this.song, required this.queue});

  final StatsSong song;
  final List<StatsSong> queue;

  static const double _largest = 290;
  static const double _radius = 24;
  static const double _playInset = 12;
  static const double _playSize = 52;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = constraints.biggest.shortestSide.clamp(0.0, _largest);
        return Center(
          child: SizedBox.square(
            dimension: side,
            child: Semantics(
              button: true,
              label: l10n.homePlaySong(song.title),
              excludeSemantics: true,
              onTap: () => _play(ref, l10n),
              child: Pressable(
                onTap: () => _play(ref, l10n),
                borderRadius: BorderRadius.circular(_radius),
                child: Stack(
                  children: [
                    _StatsCover(song: song, size: side, radius: _radius),
                    Positioned(
                      right: _playInset,
                      bottom: _playInset,
                      child: Container(
                        width: _playSize,
                        height: _playSize,
                        decoration: BoxDecoration(color: colors.primary, shape: BoxShape.circle),
                        child: Icon(AppIcons.playArrow, fill: 1, color: colors.onPrimary),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _play(WidgetRef ref, AppLocalizations l10n) => ref.read(statsPlaySongsProvider)(
    [for (final played in queue) played.id],
    listName: l10n.homeMostPlayed,
    source: ListSource.mostPlayed,
  );
}

/// The top artist's most played cover, round, and up to four artists with a bar relative to the
/// first.
class TopArtistsPicture extends StatelessWidget {
  const TopArtistsPicture({super.key, required this.listening, required this.entrance});

  final StatsListening listening;
  final Animation<double> entrance;

  static const double _faceSize = 120;
  static const double _smallestFace = 40;
  static const double _faceGap = 12;
  static const double _barHeight = 4;

  @override
  Widget build(BuildContext context) {
    final song = listening.topArtistSong;
    return LayoutBuilder(
      builder: (context, constraints) {
        // The cover gives way before the names do.
        final rows = listening.topArtists.length * _ArtistRow.heightOf(context);
        final face = math.min(_faceSize, constraints.maxHeight - rows - _faceGap);
        return FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: constraints.maxWidth,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (song != null && face >= _smallestFace) ...[
                  _StatsCover(song: song, size: face, radius: face / 2),
                  const SizedBox(height: _faceGap),
                ],
                for (final artist in listening.topArtists)
                  _ArtistRow(
                    name: artist.artist,
                    playCount: artist.playCount,
                    share: artist.playCount / listening.topArtists.first.playCount,
                    entrance: entrance,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ArtistRow extends StatelessWidget {
  const _ArtistRow({
    required this.name,
    required this.playCount,
    required this.share,
    required this.entrance,
  });

  final String name;
  final int playCount;
  final double share;
  final Animation<double> entrance;

  /// The bars grow from 120 ms for 460 ms.
  static const double _growDelayMs = 120;
  static const double _growMs = 460;

  static const double _verticalPadding = 6;
  static const double _barGap = 4;

  static double heightOf(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium!;
    final line = MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height!;
    return 2 * _verticalPadding + line + _barGap + TopArtistsPicture._barHeight;
  }

  double get _grown {
    final elapsed = entrance.value * StatsColumnChart.entranceDuration.inMilliseconds;
    return AppMotion.standard.curve.transform(((elapsed - _growDelayMs) / _growMs).clamp(0.0, 1.0));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = Theme.of(context).textTheme.bodyMedium;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: _verticalPadding),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: style?.copyWith(fontWeight: FontWeight.w500, color: colors.onSurface),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  AppLocalizations.of(context).homePlayCount(playCount),
                  style: style?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontFeatures: AppFonts.tabularFigures,
                  ),
                ),
              ],
            ),
            const SizedBox(height: _barGap),
            AnimatedBuilder(
              animation: entrance,
              builder: (context, _) => StatsShareBar(
                fraction: (share * _grown).clamp(0.0, 1.0),
                height: TopArtistsPicture._barHeight,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
