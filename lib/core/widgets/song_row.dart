import 'package:flutter/material.dart';

import '../format/duration_format.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../theme/app_typography.dart';
import 'playing_indicator.dart';
import 'pressable.dart';
import 'song_cover.dart';

/// A song in a list (spec §2 "Song row"): cover 52, title (2 lines), artist, duration, and a
/// separate ⋮ button. The song that plays shows its title in `primary` and the playing bars
/// instead of the duration.
class SongRow extends StatelessWidget {
  const SongRow({
    super.key,
    required this.title,
    required this.artist,
    required this.duration,
    required this.cover,
    this.isNowPlaying = false,
    this.isPlaying = false,
    this.onTap,
    this.onMore,
  });

  final String title;

  /// Null or empty shows "Unknown artist".
  final String? artist;
  final Duration duration;
  final CoverArt cover;

  /// This row's song is the current song.
  final bool isNowPlaying;

  /// The current song is playing (not paused): the bars move.
  final bool isPlaying;
  final VoidCallback? onTap;

  /// Opens the song menu. Null hides the ⋮ button.
  final VoidCallback? onMore;

  static const double _gap = 14;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final text = context.appText;
    final artistName = (artist == null || artist!.trim().isEmpty) ? l10n.unknownArtist : artist!;

    final titleStyle = isNowPlaying
        ? text.rowTitle.copyWith(color: colors.primary, fontWeight: AppFontWeights.semiBoldPlus)
        : text.rowTitle.copyWith(color: colors.onSurface);

    final row = Pressable(
      onTap: onTap,
      pressedScale: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.songRowMinHeight),
        child: Padding(
          padding: EdgeInsetsDirectional.only(
            start: AppSpacing.listSide,
            end: onMore == null ? AppSpacing.listSide : 0,
            top: AppSpacing.sm,
            bottom: AppSpacing.sm,
          ),
          child: Row(
            children: [
              SongCover(art: cover, size: AppSizes.rowCover, radius: AppRadii.cover),
              const SizedBox(width: _gap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: titleStyle),
                    const SizedBox(height: 1),
                    Text(
                      artistName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.rowSubtitle.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              if (isNowPlaying)
                Semantics(
                  label: l10n.songNowPlaying,
                  child: PlayingIndicator(color: colors.primary, isAnimating: isPlaying),
                )
              else
                Text(
                  formatSongDuration(duration),
                  style: text.rowTrailing.copyWith(color: colors.onSurfaceVariant),
                ),
            ],
          ),
        ),
      ),
    );

    if (onMore == null) return row;
    return Row(
      children: [
        Expanded(child: row),
        IconButton(
          onPressed: onMore,
          tooltip: l10n.songMoreFor(title),
          icon: Icon(AppIcons.moreVert, color: colors.onSurfaceVariant),
        ),
        const SizedBox(width: AppSpacing.xs),
      ],
    );
  }
}
