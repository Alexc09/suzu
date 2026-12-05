import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/song_cover.dart';
import '../../data/database/enums.dart';
import '../../platform/artwork_cache.dart';
import 'mix_wording.dart';
import 'mixes_view_model.dart';

/// The top of a sound mix page (spec §4.3): a large fan of 3 covers, the mood and "On Home now"
/// badges, the title, counts, the "Sounds like" chips and the info line.
class SoundMixHeader extends ConsumerWidget {
  const SoundMixHeader({super.key, required this.mix});

  final MixView mix;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final guesses = [...mix.styleGuesses, ...mix.languageGuesses];
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.textSide,
        8,
        AppSpacing.textSide,
        8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: _BigCoverFan(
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
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _Badge(
                icon: mix.mood == MixMood.calm ? AppIcons.spa : AppIcons.bolt,
                label: mix.moodWord(l10n),
                isFilled: true,
              ),
              if (mix.isOnHome)
                _Badge(
                  icon: AppIcons.home,
                  label: l10n.mixesOnHomeNow,
                  isFilled: false,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Semantics(
            header: true,
            child: Text(
              mix.namesTitle(l10n),
              style: textTheme.headlineSmall?.copyWith(color: colors.onSurface),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.mixesPageMeta(mix.songIds.length, mix.singingCount),
            style: textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          if (guesses.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              l10n.mixesSoundsLike,
              style: context.appText.groupLabel.copyWith(color: colors.primary),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final guess in guesses)
                  _GuessChip(
                    label: l10n.mixesGuessChip(
                      guess.displayName,
                      guess.songCount,
                    ),
                    isLanguage: guess.kind == LabelKind.language,
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Text(
            l10n.mixesGuessNote,
            style: context.appText.note.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _GuessChip extends StatelessWidget {
  const _GuessChip({required this.label, required this.isLanguage});

  final String label;
  final bool isLanguage;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      constraints: const BoxConstraints(minHeight: AppSizes.chipHeight),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        border: Border.all(color: colors.outlineVariant),
        borderRadius: AppRadii.chipRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isLanguage ? AppIcons.translate : AppIcons.graphicEq,
            size: 16,
            color: colors.onSurfaceVariant,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: context.appText.filterChip.copyWith(
                color: colors.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.icon,
    required this.label,
    required this.isFilled,
  });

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
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Three 104 dp covers: the first in front, the other two rotated ±6° at 88% behind it.
class _BigCoverFan extends StatelessWidget {
  const _BigCoverFan({required this.covers});

  final List<CoverArt> covers;

  static const double _coverSize = 104;
  static const double _sideShift = 56;
  static const double _sideScale = 0.88;
  static const double _sideTurnRadians = 6 * math.pi / 180;

  /// One cover in front, one turned to each side.
  static const int _shownCoverCount = 3;

  Widget _side(CoverArt art, double turn) => Transform.rotate(
    angle: turn,
    child: Transform.scale(
      scale: _sideScale,
      child: SongCover(art: art, size: _coverSize, radius: AppRadii.cover),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final shown = covers.take(_shownCoverCount).toList();
    return ExcludeSemantics(
      child: SizedBox(
        width: _coverSize + _sideShift * 2,
        height: _coverSize + 8,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (shown.length > 1)
              Transform.translate(
                offset: const Offset(-_sideShift, 4),
                child: _side(shown[1], -_sideTurnRadians),
              ),
            if (shown.length > 2)
              Transform.translate(
                offset: const Offset(_sideShift, 4),
                child: _side(shown[2], _sideTurnRadians),
              ),
            if (shown.isNotEmpty)
              SongCover(
                art: shown[0],
                size: _coverSize,
                radius: AppRadii.cover,
              ),
          ],
        ),
      ),
    );
  }
}
