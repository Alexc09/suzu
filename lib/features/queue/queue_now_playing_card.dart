import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/artist_name.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/playing_indicator.dart';
import '../../core/widgets/song_cover.dart';
import '../../platform/artwork_cache.dart';
import '../../data/database/app_database.dart';
import 'queue_view_model.dart';

/// Sizes of the "Now playing" card (`tonal-queue.css` `.q-now`, lines 26–36).
abstract final class _CardSizes {
  static const EdgeInsets margin = EdgeInsets.fromLTRB(
    AppSpacing.listSide,
    AppSpacing.xs,
    AppSpacing.listSide,
    AppSpacing.md,
  );
  static const EdgeInsets padding = EdgeInsets.fromLTRB(AppSpacing.lg, 14, AppSpacing.lg, 6);

  /// `.q-now-row`: 12 above the cover row, 6 below, 14 between its parts.
  static const EdgeInsets rowPadding = EdgeInsets.only(top: AppSpacing.md, bottom: 6);
  static const double rowGap = 14;
  static const double cover = 64;
  static const double coverRadius = 14;
  static const double barsEndMargin = 6;

  /// "NOW PLAYING": 650 12 with line height 1, at 80%.
  static const double labelOpacity = 0.8;
  static const double artistOpacity = 0.8;

  /// "Playing from": a 40 high line under a 1 px rule at 14%, its text at 85%.
  static const double fromMinHeight = 40;
  static const double fromRuleOpacity = 0.14;
  static const double fromOpacity = 0.85;
  static const double fromIcon = 18;
}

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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final foreground = colors.onSecondaryContainer;
    final artist = shownArtist(song.artist, l10n.unknownArtist);
    final labelStyle = textTheme.labelSmall?.copyWith(
      height: 1,
      color: foreground.withValues(alpha: _CardSizes.labelOpacity),
    );
    return Padding(
      padding: _CardSizes.margin,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.secondaryContainer,
          borderRadius: BorderRadius.circular(AppRadii.large),
        ),
        child: Padding(
          padding: _CardSizes.padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.queueNowPlaying, style: labelStyle),
              Padding(
                padding: _CardSizes.rowPadding,
                child: Row(
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(_CardSizes.coverRadius),
                        boxShadow: context.appColors.shadows,
                      ),
                      child: SongCover(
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
                        size: _CardSizes.cover,
                        radius: _CardSizes.coverRadius,
                      ),
                    ),
                    const SizedBox(width: _CardSizes.rowGap),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            song.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: AppFontWeights.semiBoldPlus,
                              color: foreground,
                            ),
                          ),
                          Text(
                            artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.appText.rowSubtitle.copyWith(
                              color: foreground.withValues(alpha: _CardSizes.artistOpacity),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: _CardSizes.rowGap),
                    // Hidden while paused (`visibility: hidden`): the place stays.
                    Visibility.maintain(
                      visible: isPlaying,
                      child: PlayingIndicator(color: foreground, isAnimating: isPlaying),
                    ),
                    const SizedBox(width: _CardSizes.barsEndMargin),
                  ],
                ),
              ),
              if (listName != null) _PlayingFrom(listName: listName!, color: foreground),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Playing from **Late night**" under a thin rule, with the queue icon (`.q-from`).
class _PlayingFrom extends StatelessWidget {
  const _PlayingFrom({required this.listName, required this.color});

  final String listName;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context).queuePlayingFrom(listName);
    final shown = color.withValues(alpha: _CardSizes.fromOpacity);
    final style = context.appText.rowSubtitle.copyWith(color: shown);
    // The list name in bold, wherever the language puts it in the sentence.
    final at = text.lastIndexOf(listName);
    final spans = at < 0
        ? [TextSpan(text: text)]
        : [
            TextSpan(text: text.substring(0, at)),
            TextSpan(
              text: listName,
              style: const TextStyle(fontWeight: AppFontWeights.semiBoldPlus),
            ),
            TextSpan(text: text.substring(at + listName.length)),
          ];
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: color.withValues(alpha: _CardSizes.fromRuleOpacity)),
        ),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: _CardSizes.fromMinHeight),
        child: Row(
          children: [
            Icon(AppIcons.queueMusic, size: _CardSizes.fromIcon, color: shown),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text.rich(
                TextSpan(children: spans),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: style,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
