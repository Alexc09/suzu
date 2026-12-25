import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/l10n/language_name.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/whole_words.dart';
import '../../core/widgets/song_cover.dart';
import '../../data/database/enums.dart';
import '../../platform/artwork_cache.dart';
import 'mix_wording.dart';
import 'mixes_view_model.dart';

/// The top of a sound mix page (spec §4.3, design `.smx-hero`): a large fan of 3 covers with the
/// mood and "On Home now" badges beside it, the title, the song and singing counts, and the
/// "Sounds like" chips.
class SoundMixHeader extends ConsumerWidget {
  const SoundMixHeader({super.key, required this.mix, required this.songCount});

  final MixView mix;

  /// The songs the page lists.
  final int songCount;

  /// `.smx-hero`: padding 8 20 12, 16 between the fan and the badges, badges 10 off the bottom.
  static const EdgeInsets _heroPadding = EdgeInsets.fromLTRB(
    AppSpacing.textSide,
    8,
    AppSpacing.textSide,
    12,
  );
  static const double _heroGap = 16;
  static const double _badgesBottom = 10;
  static const double _badgeGap = 6;

  /// `.smx-h1`: 8 above; 24 from the title to the meta line (18 + 20 − 14) and 18 below it.
  static const double _titleTop = 8;
  static const double _titleToMeta = 24;
  static const double _metaBottom = 18;

  /// `.smx-guess-h` 8 below; `.rules` 8 apart and 16 below.
  static const double _chipsBottom = 16;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final guesses = [...mix.styleGuesses, ...mix.languageGuesses];
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) > 1;
    const textSides = EdgeInsets.symmetric(horizontal: AppSpacing.textSide);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: _heroPadding,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _BigCoverFan(
                covers: [
                  for (final song in mix.exampleSongs)
                    CoverArt(
                      seedKey: '${song.id}',
                      title: song.title,
                      artworkBytes: ref
                          .watch(
                            artworkProvider((
                              mediaStoreId: song.mediaStoreId,
                              sizePx: mixArtworkPx,
                            )),
                          )
                          .value,
                    ),
                ],
              ),
              const SizedBox(width: _heroGap),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: _badgesBottom),
                  child: Wrap(
                    spacing: _badgeGap,
                    runSpacing: _badgeGap,
                    children: [
                      _Badge(
                        icon: mix.mood == MixMood.calm ? AppIcons.spa : AppIcons.bolt,
                        label: mix.moodWord(l10n),
                        isFilled: true,
                      ),
                      if (mix.isOnHome)
                        _Badge(icon: AppIcons.home, label: l10n.mixesOnHomeNow, isFilled: false),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: textSides.copyWith(top: _titleTop),
          child: Semantics(
            header: true,
            child: Text(
              mix.namesTitle(l10n),
              // Whole at large text, as every page's title.
              maxLines: isLargeText ? null : 2,
              overflow: isLargeText ? null : TextOverflow.ellipsis,
              style: textTheme.headlineMedium?.copyWith(color: colors.onSurface),
            ),
          ),
        ),
        Padding(
          padding: textSides.copyWith(top: _titleToMeta, bottom: _metaBottom),
          child: Text(
            l10n.mixesPageMeta(songCount, mix.singingCount),
            style: textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
          ),
        ),
        if (guesses.isNotEmpty) ...[
          Padding(
            padding: textSides.copyWith(bottom: AppSpacing.sm),
            child: Text(
              l10n.mixesSoundsLike,
              style: textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
            ),
          ),
          Padding(
            padding: textSides.copyWith(bottom: _chipsBottom),
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final guess in guesses)
                  _GuessChip(
                    label: guess.kind == LabelKind.language
                        ? languageName(guess.label, l10n)
                        : guess.displayName,
                    isLanguage: guess.kind == LabelKind.language,
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// The design's `.why` line: an info icon (18) and 13/18 muted text, 10 apart.
class MixInfoLine extends StatelessWidget {
  const MixInfoLine({super.key, required this.text});

  final String text;

  static const double _iconSize = 18;
  static const double _gap = 10;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        Icon(AppIcons.info, size: _iconSize, color: colors.onSurfaceVariant),
        const SizedBox(width: _gap),
        Expanded(
          child: Text(text, style: context.appText.note.copyWith(color: colors.onSurfaceVariant)),
        ),
      ],
    );
  }
}

/// One "Sounds like" guess (design `.rule`): a 32 high `secondaryContainer` chip with the name;
/// languages start with a translate icon. Not tappable.
class _GuessChip extends StatelessWidget {
  const _GuessChip({required this.label, required this.isLanguage});

  final String label;
  final bool isLanguage;

  static const double _iconSize = 16;
  static const double _iconGap = 4;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      constraints: const BoxConstraints(minHeight: AppSizes.chipHeight),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: AppRadii.chipRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isLanguage) ...[
            Icon(AppIcons.translate, size: _iconSize, color: colors.onSecondaryContainer),
            const SizedBox(width: _iconGap),
          ],
          Flexible(
            child: Text(
              label,
              style: context.appText.rowSubtitle.copyWith(color: colors.onSecondaryContainer),
            ),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.icon, required this.label, required this.isFilled});

  /// Spec §2 "Mix card": the mood and "On Home" badges are 24 high, icon 15.
  static const double _height = 24;
  static const double _iconSize = 15;

  final IconData icon;
  final String label;
  final bool isFilled;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final foreground = isFilled ? colors.onSecondaryContainer : colors.primary;
    return Container(
      constraints: const BoxConstraints(minHeight: _height),
      padding: const EdgeInsetsDirectional.fromSTEB(7, 2, 10, 2),
      decoration: BoxDecoration(
        color: isFilled ? colors.secondaryContainer : null,
        border: isFilled ? null : Border.all(color: colors.outlineVariant),
        borderRadius: AppRadii.chipRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: _iconSize, color: foreground),
          const SizedBox(width: 4),
          Flexible(
            child: WholeWords(
              child: Text(
                label,
                style: Theme.of(
                  context,
                ).textTheme.labelMedium?.copyWith(color: foreground, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Three 104 dp covers in a 150 × 120 box (design `.smx-fan.lg`): the first in front, the other
/// two rotated ±6° at 88 % behind it, 23 dp to each side.
class _BigCoverFan extends StatelessWidget {
  const _BigCoverFan({required this.covers});

  final List<CoverArt> covers;

  static const double _width = 150;
  static const double _height = 120;
  static const double _coverSize = 104;
  static const double _coverTop = 8;
  static const double _coverRadius = 20;
  static const double _frontLeft = 23;
  static const double _sideScale = 0.88;
  static const double _sideTurnRadians = 6 * math.pi / 180;

  /// One cover in front, one turned to each side.
  static const int _shownCoverCount = 3;

  Widget _cover(CoverArt art, {required double left, double turn = 0}) => Positioned(
    left: left,
    top: _coverTop,
    child: Transform.rotate(
      angle: turn,
      child: Transform.scale(
        scale: turn == 0 ? 1 : _sideScale,
        child: SongCover(art: art, size: _coverSize, radius: _coverRadius),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final shown = covers.take(_shownCoverCount).toList();
    return ExcludeSemantics(
      child: SizedBox(
        width: _width,
        height: _height,
        child: Stack(
          children: [
            if (shown.length > 1) _cover(shown[1], left: 0, turn: -_sideTurnRadians),
            if (shown.length > 2) _cover(shown[2], left: 2 * _frontLeft, turn: _sideTurnRadians),
            if (shown.isNotEmpty) _cover(shown[0], left: _frontLeft),
          ],
        ),
      ),
    );
  }
}
