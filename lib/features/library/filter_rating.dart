import 'package:flutter/material.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';

import 'filter_words.dart';
import 'song_filter.dart';

/// "Rating" in Filter songs: five stars, where star 4 means "4 stars or more", and a line that
/// says so with the number of songs.
class FilterRatingPicker extends StatelessWidget {
  const FilterRatingPicker({
    super.key,
    required this.minStars,
    required this.counts,
    required this.onTapStar,
    required this.onClear,
  });

  /// The picked star; null is any rating.
  final int? minStars;
  final FilterCounts counts;
  final ValueChanged<int> onTapStar;
  final VoidCallback onClear;

  static const double _starIcon = 32;

  /// Pulls the stars out, so the first star's shape (not its 48 dp tap area) lines up with the
  /// text below it.
  static const double _starsPull = 9;

  static const double _lineMinHeight = 32;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final lineStyle = Theme.of(context).textTheme.bodyLarge;
    final picked = minStars;
    if (picked == null && !counts.hasRatedSongs) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.textSide),
        child: Text(
          l10n.libraryFilterRatingNone,
          style: context.appText.note.copyWith(color: colors.onSurfaceVariant),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: AppSpacing.textSide - _starsPull),
          child: Semantics(
            container: true,
            explicitChildNodes: true,
            label: l10n.libraryFilterRatingGroup,
            child: Wrap(
              children: [
                for (var stars = 1; stars <= filterMaxStars; stars++)
                  IconButton(
                    onPressed: () => onTapStar(stars),
                    tooltip: starsOrMoreText(l10n, stars),
                    isSelected: stars == picked,
                    icon: Icon(
                      AppIcons.star,
                      size: _starIcon,
                      fill: picked != null && stars <= picked ? 1 : 0,
                      color: picked != null && stars <= picked
                          ? colors.primary
                          : colors.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.textSide),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _lineMinHeight),
            child: Row(
              children: [
                Expanded(
                  child: picked == null
                      ? Text(l10n.libraryFilterRatingAny, style: lineStyle)
                      : Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: starsOrMoreText(l10n, picked),
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              TextSpan(
                                text: l10n.libraryFilterRatingCount(counts.starCounts[picked] ?? 0),
                              ),
                            ],
                          ),
                          style: lineStyle,
                        ),
                ),
                if (picked != null)
                  TextButton(onPressed: onClear, child: Text(l10n.libraryFilterRatingAny)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
