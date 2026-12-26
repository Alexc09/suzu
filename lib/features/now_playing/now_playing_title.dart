import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/artist_name.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/save_or_tell.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../platform/models.dart';
import 'now_playing_view_model.dart';
import 'shown_song.dart';

/// The title, the artist and the heart.
class NowPlayingTitle extends ConsumerWidget {
  const NowPlayingTitle({
    super.key,
    required this.songId,
    this.isCompact = false,
    this.isOneLine = false,
  });

  /// The song the heart belongs to. The words may still be those of the song before it, for a moment.
  final int songId;

  /// Beside the small cover in lyrics mode.
  final bool isCompact;

  /// With [isCompact]: in the slim line above the chords in landscape.
  final bool isOneLine;

  /// `.np-meta { gap: 8px }`: between the titles and the heart.
  static const double _heartGap = AppSpacing.sm;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final song = ref.watch(shownSongProvider);
    final isFavourite = ref.watch(nowPlayingIsFavouriteProvider(songId));
    // Not "Unknown artist" while the first song's row is still being read.
    final artist = song == null ? '' : shownArtist(song.artist, l10n.unknownArtist);
    final (titleBase, artistBase, artistGap) = isCompact
        ? (
            isOneLine ? AppLyricsText.slimTitle : AppLyricsText.compactTitle,
            AppLyricsText.compactArtist,
            isOneLine ? 0.0 : 1.0,
          )
        : (NowPlayingText.title, NowPlayingText.artist, 2.0);
    final titleStyle = titleBase.copyWith(color: colors.onSurface);
    final artistStyle = artistBase.copyWith(color: colors.onSurfaceVariant);
    final texts = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          song?.title ?? '',
          maxLines: isOneLine ? 1 : 2,
          overflow: TextOverflow.ellipsis,
          style: titleStyle,
        ),
        SizedBox(height: artistGap),
        Text(artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: artistStyle),
      ],
    );
    return Row(
      crossAxisAlignment: isCompact ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        Expanded(
          child: isCompact
              ? texts
              : Stack(
                  children: [
                    // Under the big cover the block is always as high as a 2-line title and the
                    // artist, so the controls below keep their place when a 2-line title gives
                    // way to a 1-line one (review R1-A06). The spare line goes below the artist.
                    ExcludeSemantics(
                      child: Opacity(
                        opacity: 0,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('\n', maxLines: 2, style: titleStyle),
                            SizedBox(height: artistGap),
                            Text(' ', maxLines: 1, style: artistStyle),
                          ],
                        ),
                      ),
                    ),
                    texts,
                  ],
                ),
        ),
        // A file opened from another app can't be a Favourite.
        if (!isOpenedFile(songId)) ...[
          const SizedBox(width: _heartGap),
          IconButton(
            onPressed: () async {
              final actions = ref.read(nowPlayingActionsProvider);
              final isNowFavourite = await saveOrTell(
                context,
                () => actions.toggleFavourite(songId),
              );
              if (isNowFavourite == null || !context.mounted) return;
              // No action on this pop-up (design `toggleLike`).
              showAppSnackBar(
                context,
                message: isNowFavourite
                    ? l10n.nowPlayingAddedToFavourites
                    : l10n.nowPlayingRemovedFromFavourites,
              );
            },
            tooltip: isFavourite ? l10n.nowPlayingRemoveFavourite : l10n.nowPlayingAddFavourite,
            icon: Icon(
              AppIcons.favorite,
              fill: isFavourite ? 1 : 0,
              color: isFavourite ? colors.primary : colors.onSurface,
            ),
          ),
        ],
      ],
    );
  }
}
