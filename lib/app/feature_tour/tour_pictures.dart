import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../features/onboarding/onboarding_step_layout.dart';
import 'tour_picture_parts.dart';

/// The pictures of the feature tour (tonal-tour.css "the pictures"): parts of the app with made-up
/// songs, because the library is still empty or being read. The screen reader skips them: the title
/// and the text under them say it.

/// The rounded area a picture stands in (prototype `.tr-art`).
class TourPictureFrame extends StatelessWidget {
  const TourPictureFrame({super.key, required this.child}) : _isSideways = false;

  /// As high as its place, on a phone held sideways: a picture that is too high for it is drawn
  /// smaller.
  const TourPictureFrame.sideways({super.key, required this.child}) : _isSideways = true;

  final Widget child;
  final bool _isSideways;

  static const double _minHeight = 300;
  static const EdgeInsets _margin = EdgeInsets.fromLTRB(16, 4, 16, 16);
  static const EdgeInsets _padding = EdgeInsets.symmetric(horizontal: 16, vertical: 24);

  static const EdgeInsetsDirectional _sidewaysMargin = EdgeInsetsDirectional.fromSTEB(16, 4, 8, 12);
  static const EdgeInsets _sidewaysPadding = EdgeInsets.all(12);

  /// A picture's text grows less than the page's: its tiles and cards are only so wide, and the
  /// title below is what has to be read.
  static const double _largestTextScale = 1.3;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      constraints: BoxConstraints(minHeight: _isSideways ? 0 : _minHeight),
      margin: _isSideways ? _sidewaysMargin : _margin,
      padding: _isSideways ? _sidewaysPadding : _padding,
      decoration: BoxDecoration(
        color: context.colors.surfaceContainer,
        borderRadius: BorderRadius.circular(AppRadii.large),
      ),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: _largestTextScale,
        child: _isSideways
            ? LayoutBuilder(
                builder: (context, constraints) => FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SizedBox(
                    width: constraints.maxWidth,
                    child: Center(child: child),
                  ),
                ),
              )
            : Center(child: child),
      ),
    ),
  );
}

class _BigCover extends StatelessWidget {
  const _BigCover(this.song);

  final TourSampleSong song;

  @override
  Widget build(BuildContext context) {
    final cover = TourCover.big(song);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(cover.radius),
        boxShadow: AppColors.of(context).shadows,
      ),
      child: cover,
    );
  }
}

/// Comes in with a small pop, each [index] a little later (prototype `trPop`).
class _Pop extends StatelessWidget {
  const _Pop({required this.index, required this.child});

  final int index;
  final Widget child;

  static const Duration _length = Duration(milliseconds: 420);
  static const Duration _firstDelay = Duration(milliseconds: 120);
  static const Duration _delayStep = Duration(milliseconds: 70);
  static const double _smallestScale = 0.7;

  @override
  Widget build(BuildContext context) {
    if (AppMotion.isReduced(context)) return child;
    final delay = _firstDelay + _delayStep * index;
    final whole = delay + _length;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: whole,
      curve: Interval(
        delay.inMilliseconds / whole.inMilliseconds,
        1,
        curve: AppMotion.bouncy.curve,
      ),
      builder: (_, shown, child) => Opacity(
        opacity: shown.clamp(0, 1),
        child: Transform.scale(scale: _smallestScale + (1 - _smallestScale) * shown, child: child),
      ),
      child: child,
    );
  }
}

/// A song with the tags the analysis gives it.
class SongAnalysisPicture extends StatelessWidget {
  const SongAnalysisPicture({super.key});

  static const int _bpm = 92;
  static const double _tagGap = 6;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tags = [
      l10n.featureTourSampleStyle,
      l10n.moodName('relaxed'),
      l10n.moodName('acoustic'),
      l10n.libraryTempoBpm(_bpm),
      l10n.tagFixKeyValue('D', 'major'),
      l10n.languageEn,
    ];
    return TourPictureParts([
      const _BigCover(TourSampleSong.a),
      const TourSongWords(TourSampleSong.a, alignment: CrossAxisAlignment.center),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: tourCardWidth),
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: _tagGap,
          runSpacing: _tagGap,
          children: [for (final (index, tag) in tags.indexed) _Pop(index: index, child: _Tag(tag))],
        ),
      ),
    ]);
  }
}

/// Prototype `.tr-tag`.
class _Tag extends StatelessWidget {
  const _Tag(this.text);

  final String text;

  static const EdgeInsets _padding = EdgeInsets.symmetric(horizontal: 12, vertical: 6);

  @override
  Widget build(BuildContext context) => Container(
    padding: _padding,
    decoration: BoxDecoration(
      color: context.colors.secondaryContainer,
      borderRadius: AppRadii.chipRadius,
    ),
    child: Text(
      text,
      style: context.appText.tagChip.copyWith(
        fontWeight: FontWeight.w600,
        color: context.colors.onSecondaryContainer,
      ),
    ),
  );
}

/// A smart playlist's rules and the songs that fit them.
class SmartPlaylistPicture extends StatelessWidget {
  const SmartPlaylistPicture({super.key});

  static const int _belowBpm = 110;
  static const int _songCount = 38;
  static const double _radius = 20;
  static const double _countSize = 15;
  static const EdgeInsets _fitsPadding = EdgeInsets.fromLTRB(8, 8, 8, 4);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final mood = l10n.moodName('relaxed');
    final tempo = l10n.libraryTempoBpm(_belowBpm);
    return TourPictureParts([
      Container(
        width: tourCardWidth,
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(_radius),
          boxShadow: AppColors.of(context).shadows,
        ),
        child: Column(
          spacing: AppSpacing.xs,
          children: [
            _Rule(icon: AppIcons.mood, text: l10n.featureTourRuleMood(mood), value: mood),
            _Rule(icon: AppIcons.speed, text: l10n.featureTourRuleTempo(tempo), value: tempo),
            Padding(
              padding: _fitsPadding,
              child: Row(
                spacing: AppSpacing.md,
                children: [
                  const _CoverRow([
                    TourSampleSong.b,
                    TourSampleSong.c,
                    TourSampleSong.d,
                    TourSampleSong.e,
                  ]),
                  Expanded(
                    child: Text(
                      l10n.smartValueSongs(_songCount),
                      style: context.appText.rowTitle.copyWith(
                        fontSize: _countSize,
                        fontWeight: FontWeight.w700,
                        color: context.colors.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      TourCaption(icon: AppIcons.bolt, text: l10n.featureTourJoinCaption),
    ]);
  }
}

/// Prototype `.tr-rule`: [value] is the bold part of [text].
class _Rule extends StatelessWidget {
  const _Rule({required this.icon, required this.text, required this.value});

  final IconData icon;
  final String text;
  final String value;

  static const double _minHeight = 48;
  static const double _iconSize = 22;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: _minHeight),
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
    decoration: BoxDecoration(
      color: context.colors.surfaceContainer,
      borderRadius: BorderRadius.circular(AppRadii.cover),
    ),
    child: Row(
      spacing: AppSpacing.md,
      children: [
        Icon(icon, size: _iconSize, color: context.colors.primary),
        Expanded(
          child: Text.rich(
            boldPartsSpan(text, [value]),
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: context.colors.onSurface),
          ),
        ),
      ],
    ),
  );
}

/// Covers that overlap, each with a ring in the background colour (prototype `.tr-stack`).
class _CoverRow extends StatelessWidget {
  const _CoverRow(this.songs);

  final List<TourSampleSong> songs;

  static const double _size = 40;
  static const double _ring = 2;
  static const double _step = 28;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: _size + _step * (songs.length - 1),
    height: _size,
    child: Stack(
      children: [
        for (final (index, song) in songs.indexed)
          PositionedDirectional(
            start: _step * index,
            child: Container(
              padding: const EdgeInsets.all(_ring),
              decoration: BoxDecoration(
                color: context.colors.surface,
                borderRadius: AppRadii.chipRadius,
              ),
              child: TourCover(song, size: _size - 2 * _ring, radius: AppRadii.chip - _ring),
            ),
          ),
      ],
    ),
  );
}

/// A song and four that sound close to it.
class SimilarSongsPicture extends StatelessWidget {
  const SimilarSongsPicture({super.key});

  static const double _gap = 10;
  static const double _nearWidth = 60;
  static const double _nearCover = 52;
  static const double _nearTextSize = 11;
  static const double _nearTextLineHeight = 14;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final muted = context.colors.onSurfaceVariant;
    return TourPictureParts([
      Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.sm,
        children: [
          const _BigCover(TourSampleSong.b),
          Text(
            l10n.featureTourMoreLike(TourSampleSong.b.title(l10n)),
            textAlign: TextAlign.center,
            style: context.appText.note.copyWith(color: muted),
          ),
        ],
      ),
      Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: _gap,
        children: [
          for (final (index, song) in const [
            TourSampleSong.a,
            TourSampleSong.d,
            TourSampleSong.e,
            TourSampleSong.f,
          ].indexed)
            _Pop(
              index: index,
              child: SizedBox(
                width: _nearWidth,
                child: Column(
                  spacing: AppSpacing.xs,
                  children: [
                    TourCover(song, size: _nearCover, radius: AppRadii.smallCover),
                    Text(
                      song.title(l10n),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.appText.caption.copyWith(
                        fontSize: _nearTextSize,
                        height: _nearTextLineHeight / _nearTextSize,
                        color: muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      TourCaption(icon: AppIcons.shuffle, text: l10n.featureTourShuffleCaption),
    ]);
  }
}
