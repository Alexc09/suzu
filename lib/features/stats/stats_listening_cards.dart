import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/shuffle/list_source.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/song_cover.dart';
import '../../data/repositories/play_history_repository.dart'
    show ArtistPlayCount;
import '../../platform/artwork_cache.dart';
import 'stats_seams.dart';
import 'stats_view_model.dart';

/// Cover size asked for Stats' 44 dp covers.
const int statsArtworkPx = 192;

/// "4 h 12 min" or "45 min" (whole minutes, rounded).
String listeningTimeText(AppLocalizations l10n, int playedMs) {
  final minutes = (playedMs / Duration.millisecondsPerMinute).round();
  final hours = minutes ~/ Duration.minutesPerHour;
  final rest = minutes % Duration.minutesPerHour;
  return hours > 0
      ? l10n.statsHoursMinutes(hours, rest)
      : l10n.statsMinutes(rest);
}

/// `.st-card`: a rounded `surfaceContainer` card, 16 from the sides, 12 apart.
class StatsCard extends StatelessWidget {
  const StatsCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  /// Null is `surfaceContainer`; the hero card uses `secondaryContainer`.
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.listSide,
      0,
      AppSpacing.listSide,
      AppSpacing.md,
    ),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: color ?? context.colors.surfaceContainer,
        borderRadius: BorderRadius.circular(AppRadii.large),
      ),
      child: Padding(padding: padding, child: child),
    ),
  );
}

/// `.st-h`: the card's title, with optional small text or a [tag] at the end.
class StatsCardTitle extends StatelessWidget {
  const StatsCardTitle(this.title, {super.key, this.trailing, this.tag});

  final String title;
  final String? trailing;
  final Widget? tag;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: context.appText.statsCardTitle.copyWith(
                  color: colors.onSurface,
                ),
              ),
            ),
          ),
          if (trailing != null)
            // `.dev-sub`: 500 13.
            Text(
              trailing!,
              style: context.appText.rowSubtitle.copyWith(
                fontWeight: FontWeight.w500,
                color: colors.onSurfaceVariant,
              ),
            ),
          ?tag,
        ],
      ),
    );
  }
}

/// Listening time: the total over the span, then one bar per 7 days (oldest on the left).
class ListeningTimeCard extends StatelessWidget {
  const ListeningTimeCard({super.key, required this.listening});

  final StatsListening listening;

  static const double _barAreaHeight = 88;
  static const Radius _barTop = Radius.circular(10);
  static const Radius _barBottom = Radius.circular(4);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final caption = Theme.of(context).textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
      fontFeatures: AppFonts.tabularFigures,
    );
    final weeks = listening.playedMsPerWeek;
    final longestMs = weeks.fold(
      0,
      (longest, ms) => ms > longest ? ms : longest,
    );
    return StatsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatsCardTitle(
            l10n.statsListeningTime,
            trailing: l10n.statsLastWeeks(listening.weekCount),
          ),
          Text(
            listeningTimeText(l10n, listening.totalPlayedMs),
            style: context.appText.statsBigNumber.copyWith(
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < weeks.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(
                  child: _WeekBar(
                    label: l10n.statsWeekAgo(weeks.length - 1 - i),
                    time: listeningTimeText(l10n, weeks[i]),
                    heightFraction: longestMs == 0 ? 0 : weeks[i] / longestMs,
                    captionStyle: caption,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _WeekBar extends StatelessWidget {
  const _WeekBar({
    required this.label,
    required this.time,
    required this.heightFraction,
    required this.captionStyle,
  });

  final String label;
  final String time;
  final double heightFraction;
  final TextStyle? captionStyle;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      label: AppLocalizations.of(context).statsWeekBar(label, time),
      excludeSemantics: true,
      child: Column(
        children: [
          Text(
            time,
            maxLines: 1,
            overflow: TextOverflow.fade,
            softWrap: false,
            style: captionStyle,
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: ListeningTimeCard._barAreaHeight,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: FractionallySizedBox(
                heightFactor: heightFraction,
                widthFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: context.colors.primary,
                    borderRadius: const BorderRadius.vertical(
                      top: ListeningTimeCard._barTop,
                      bottom: ListeningTimeCard._barBottom,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(label, textAlign: TextAlign.center, style: captionStyle),
        ],
      ),
    ),
  );
}

/// Most played songs: rank, cover, title and artist, plays. Tapping one plays the list from it.
class MostPlayedSongsCard extends ConsumerWidget {
  const MostPlayedSongsCard({super.key, required this.songs});

  final List<StatsSong> songs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return StatsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatsCardTitle(l10n.statsMostPlayedSongs),
          for (var i = 0; i < songs.length; i++)
            _MostPlayedRow(
              rank: i + 1,
              song: songs[i],
              onTap: () => ref.read(statsPlaySongsProvider)(
                [for (final song in songs) song.id],
                listName: l10n.statsMostPlayedSongs,
                startIndex: i,
                source: ListSource.mostPlayed,
              ),
            ),
        ],
      ),
    );
  }
}

class _MostPlayedRow extends ConsumerWidget {
  const _MostPlayedRow({
    required this.rank,
    required this.song,
    required this.onTap,
  });

  final int rank;
  final StatsSong song;
  final VoidCallback onTap;

  static const double _minHeight = 56;
  static const double _rankWidth = 16;
  static const double _titleLineHeight = 19;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final artist = song.artist.trim().isEmpty
        ? l10n.unknownArtist
        : song.artist;
    final muted = colors.onSurfaceVariant;
    return Pressable(
      onTap: onTap,
      borderRadius: AppRadii.cardRadius,
      semanticLabel: l10n.homePlaySong(song.title),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: _minHeight),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              SizedBox(
                width: _rankWidth,
                child: Text(
                  '$rank',
                  textAlign: TextAlign.center,
                  // `.dev-rank`: Figtree 650 14.
                  style: context.appText.cardTitle.copyWith(
                    fontWeight: AppFontWeights.semiBoldPlus,
                    color: muted,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              SongCover(
                art: CoverArt(
                  seedKey: '${song.id}',
                  title: song.title,
                  artworkBytes: ref
                      .watch(
                        artworkProvider((
                          mediaStoreId: song.mediaStoreId,
                          sizePx: statsArtworkPx,
                        )),
                      )
                      .value,
                ),
                size: AppSizes.smallCover,
                radius: AppRadii.smallCover,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      song.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      // `.dev-top-m b`: 500 14/19.
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                        height: _titleLineHeight / textTheme.bodyMedium!.fontSize!,
                        color: colors.onSurface,
                      ),
                    ),
                    Text(
                      artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(color: muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Text(
                l10n.homePlayCount(song.playCount),
                style: context.appText.rowTrailing.copyWith(color: muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Top artists: name and plays, with a bar relative to the first.
class TopArtistsCard extends StatelessWidget {
  const TopArtistsCard({super.key, required this.artists});

  final List<ArtistPlayCount> artists;

  static const double _barHeight = 4;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final mostPlays = artists.first.playCount;
    return StatsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatsCardTitle(l10n.statsTopArtists),
          for (final artist in artists)
            MergeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            artist.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w500,
                              color: colors.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Text(
                          l10n.homePlayCount(artist.playCount),
                          style: textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontFeatures: AppFonts.tabularFigures,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2 + _barHeight / 2),
                    StatsShareBar(
                      fraction: artist.playCount / mostPlays,
                      height: _barHeight,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// `.bar`: a 4 dp `surfaceContainerHigh` track filled in `primary` up to [fraction].
class StatsShareBar extends StatelessWidget {
  const StatsShareBar({super.key, required this.fraction, required this.height});

  final double fraction;
  final double height;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(height);
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: context.colors.surfaceContainerHigh,
        borderRadius: radius,
      ),
      alignment: AlignmentDirectional.centerStart,
      child: FractionallySizedBox(
        widthFactor: fraction,
        heightFactor: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: context.colors.primary,
            borderRadius: radius,
          ),
        ),
      ),
    );
  }
}
