import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/playing_indicator.dart';
import '../../core/widgets/song_cover.dart';
import '../../platform/artwork_cache.dart';
import '../../data/database/app_database.dart';
import 'queue_view_model.dart';

/// The "Now playing" card at the top of the queue (spec §4.17 item 2).
class QueueNowPlayingCard extends ConsumerWidget {
  const QueueNowPlayingCard({
    super.key,
    required this.song,
    required this.isPlaying,
    required this.listName,
  });

  final Song song;
  final bool isPlaying;
  final String? listName;

  /// Spec §4.17 item 2: the card's cover is 64.
  static const double _coverSize = 64;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final foreground = colors.onSecondaryContainer;
    final artist = song.artist.trim().isEmpty
        ? l10n.unknownArtist
        : song.artist;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.listSide,
        AppSpacing.sm,
        AppSpacing.listSide,
        AppSpacing.sm,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.secondaryContainer,
          borderRadius: BorderRadius.circular(AppRadii.large),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.queueNowPlaying,
                style: textTheme.labelSmall?.copyWith(color: foreground),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  SongCover(
                    art: CoverArt(
                      seedKey: '${song.id}',
                      title: song.title,
                      artworkBytes: ref
                          .watch(
                            artworkProvider((
                              mediaStoreId: song.mediaStoreId,
                              sizePx: queueArtworkPx,
                            )),
                          )
                          .value,
                    ),
                    size: _coverSize,
                    radius: AppRadii.cover,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          song.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium?.copyWith(
                            color: foreground,
                          ),
                        ),
                        Text(
                          artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodyMedium?.copyWith(
                            color: foreground,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PlayingIndicator(color: foreground, isAnimating: isPlaying),
                ],
              ),
              if (listName != null) ...[
                Divider(
                  color: foreground.withValues(alpha: 0.2),
                  height: AppSpacing.xl,
                ),
                Text(
                  l10n.queuePlayingFrom(listName!),
                  style: textTheme.bodyMedium?.copyWith(color: foreground),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
