import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/double_tap_guard.dart';
import '../../core/widgets/save_or_tell.dart';
import '../../data/repositories/favourites_repository.dart' show maxStars, minStars;
import 'now_playing_view_model.dart';
import 'song_info_card.dart';
import 'song_info_parts.dart';

/// Stars are 30 (spec §2 "Star rating").
const double _starIconSize = 30;

/// The stars, with a line below that says what they do.
class SongInfoRating extends ConsumerWidget {
  const SongInfoRating({super.key, required this.songId});

  final int songId;

  /// The stars are pulled 12 towards the start, so the first star's glyph
  /// lines up with the label (design `.stars` margin 2 0 0 −12).
  static const double _starsPull = 12;
  static const double _starsTopGap = 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final rating = ref.watch(songRatingProvider(songId)).value;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return SongInfoCard(
      child: Padding(
        padding: songInfoRowPadding,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(AppIcons.starRate, size: songInfoRowIconSize, color: colors.onSurfaceVariant),
            const SizedBox(width: songInfoRowIconGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.nowPlayingRatingLabel, style: songInfoLabelStyle(context)),
                  const SizedBox(height: _starsTopGap),
                  Transform.translate(
                    offset: Offset(isRtl ? _starsPull : -_starsPull, 0),
                    child: Wrap(
                      children: [
                        for (var stars = minStars; stars <= maxStars; stars++)
                          IconButton(
                            onPressed: () {
                              // It would clear the stars that the first tap set.
                              DoubleTapGuard.ignoreSecondTap(context);
                              final rating = ref.read(songRatingProvider(songId).notifier);
                              saveOrTell(context, () async {
                                await rating.tapStar(stars);
                                return true;
                              });
                            },
                            tooltip: l10n.nowPlayingRateStars(stars),
                            isSelected: rating != null && stars <= rating,
                            icon: Icon(
                              AppIcons.star,
                              size: _starIconSize,
                              fill: rating != null && stars <= rating ? 1 : 0,
                              color: rating != null && stars <= rating
                                  ? colors.primary
                                  : colors.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Text(
                    rating == null ? l10n.nowPlayingRatingNote : l10n.nowPlayingRatingNoteRated,
                    style: songInfoLabelStyle(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
