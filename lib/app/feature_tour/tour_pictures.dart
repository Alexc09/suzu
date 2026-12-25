import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/song_cover.dart';
import '../../core/widgets/whole_words.dart';
import '../../data/chords/chord_names.dart';
import '../../data/sound/sound_effect.dart';
import '../../features/now_playing/chords/chord_name_text.dart';
import '../../features/onboarding/onboarding_step_layout.dart';
import '../../shared/effects/effects_wording.dart';

/// The pictures of the feature tour (tonal-tour.css "the pictures"): parts of the app with made-up
/// songs, because the library is still empty or being read. The screen reader skips them: the title
/// and the text under them say it.

const double _wideCard = 300;

/// The made-up songs, by their id in `featureTourSampleSong`.
enum _SampleSong {
  a,
  b,
  c,
  d,
  e,
  f;

  String title(AppLocalizations l10n) => l10n.featureTourSampleSong(name);
  String artist(AppLocalizations l10n) => l10n.featureTourSampleArtist(name);
}

/// The rounded area a picture stands in (prototype `.tr-art`).
class TourPictureFrame extends StatelessWidget {
  const TourPictureFrame({super.key, required this.child});

  final Widget child;

  static const double _minHeight = 300;
  static const EdgeInsets _margin = EdgeInsets.fromLTRB(16, 4, 16, 16);
  static const EdgeInsets _padding = EdgeInsets.symmetric(horizontal: 16, vertical: 24);

  /// A picture's text grows less than the page's: its tiles and cards are only so wide, and the
  /// title below is what has to be read.
  static const double _largestTextScale = 1.3;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      constraints: const BoxConstraints(minHeight: _minHeight),
      margin: _margin,
      padding: _padding,
      decoration: BoxDecoration(
        color: context.colors.surfaceContainer,
        borderRadius: BorderRadius.circular(AppRadii.large),
      ),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: _largestTextScale,
        child: Center(child: child),
      ),
    ),
  );
}

/// The parts of a picture below each other (prototype `.tr-art { gap: 14px }`).
class _Parts extends StatelessWidget {
  const _Parts(this.children);

  final List<Widget> children;

  static const double _gap = 14;

  @override
  Widget build(BuildContext context) =>
      Column(mainAxisSize: MainAxisSize.min, spacing: _gap, children: children);
}

class _Cover extends StatelessWidget {
  const _Cover(this.song, {required this.size, required this.radius});

  /// `.tr-cv-big`.
  const _Cover.big(this.song) : size = 132, radius = 20;

  final _SampleSong song;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) => SongCover(
    art: CoverArt(// With this prefix the six songs get six colours.
      seedKey: 'sample${song.name}', title: song.title(AppLocalizations.of(context))),
    size: size,
    radius: radius,
  );
}

class _BigCover extends StatelessWidget {
  const _BigCover(this.song);

  final _SampleSong song;

  @override
  Widget build(BuildContext context) {
    final cover = _Cover.big(song);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(cover.radius),
        boxShadow: AppColors.of(context).shadows,
      ),
      child: cover,
    );
  }
}

/// A song's title and artist (prototype `.tr-song`).
class _SongWords extends StatelessWidget {
  const _SongWords(this.song, {required this.alignment});

  final _SampleSong song;
  final CrossAxisAlignment alignment;

  static const double _titleSize = 16;
  static const double _titleLineHeight = 22;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: alignment,
      children: [
        Text(
          song.title(l10n),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.appText.rowTitle.copyWith(
            fontSize: _titleSize,
            height: _titleLineHeight / _titleSize,
            fontWeight: AppFontWeights.semiBoldPlus,
            color: context.colors.onSurface,
          ),
        ),
        Text(
          song.artist(l10n),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.appText.note.copyWith(color: context.colors.onSurfaceVariant),
        ),
      ],
    );
  }
}

/// An icon and a line under a picture (prototype `.tr-cap`).
class _Caption extends StatelessWidget {
  const _Caption({required this.icon, required this.text, this.iconColor});

  final IconData icon;
  final String text;

  /// Null: `primary`.
  final Color? iconColor;

  static const double _iconSize = 18;
  static const double _gap = 6;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: _wideCard),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: _gap,
      children: [
        Icon(icon, size: _iconSize, color: iconColor ?? context.colors.primary),
        Flexible(
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: context.appText.note.copyWith(color: context.colors.onSurfaceVariant),
          ),
        ),
      ],
    ),
  );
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
    return _Parts([
      const _BigCover(_SampleSong.a),
      const _SongWords(_SampleSong.a, alignment: CrossAxisAlignment.center),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _wideCard),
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
    return _Parts([
      Container(
        width: _wideCard,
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
                  const _CoverRow([_SampleSong.b, _SampleSong.c, _SampleSong.d, _SampleSong.e]),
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
      _Caption(icon: AppIcons.bolt, text: l10n.featureTourJoinCaption),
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

  final List<_SampleSong> songs;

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
              child: _Cover(song, size: _size - 2 * _ring, radius: AppRadii.chip - _ring),
            ),
          ),
      ],
    ),
  );
}

/// Effect tiles, ready-made sounds and one of the user's own.
class EffectsPicture extends StatelessWidget {
  const EffectsPicture({super.key});

  static const double _width = 312;
  static const double _chipGap = 6;

  /// Three in a row. [from] and [to] are the filled part, as shares of the width: Stereo width fills
  /// from its middle, as in "EQ & FX".
  static const List<List<({SoundEffect effect, IconData icon, double from, double to})>> _tiles = [
    [
      (effect: SoundEffect.reverb, icon: AppIcons.spatialAudio, from: 0, to: 0.4),
      (effect: SoundEffect.delay, icon: AppIcons.animation, from: 0, to: 0),
      (effect: SoundEffect.eightD, icon: AppIcons.threeSixty, from: 0, to: 0.65),
    ],
    [
      (effect: SoundEffect.lofi, icon: AppIcons.radio, from: 0, to: 0),
      (effect: SoundEffect.lowerVocals, icon: AppIcons.voiceOverOff, from: 0, to: 0),
      (effect: SoundEffect.stereoWidth, icon: AppIcons.swapHoriz, from: 0.5, to: 0.8),
    ],
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final wording = EffectsWording(l10n);
    return _Parts([
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _width),
        child: Column(
          spacing: AppSpacing.sm,
          children: [
            for (final row in _tiles)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.sm,
                  children: [
                    for (final tile in row)
                      Expanded(
                        child: _EffectTile(
                          icon: tile.icon,
                          name: wording.nameOf(tile.effect),
                          from: tile.from,
                          to: tile.to,
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: _chipGap,
        runSpacing: _chipGap,
        children: [
          _SoundChip(wording.readyMadeName('slowed')),
          _SoundChip(wording.readyMadeName('nightcore')),
          _SoundChip(l10n.featureTourSampleSound, isOwn: true),
        ],
      ),
    ]);
  }
}

/// Prototype `.tr-tile`.
class _EffectTile extends StatelessWidget {
  const _EffectTile({required this.icon, required this.name, required this.from, required this.to});

  final IconData icon;
  final String name;
  final double from;
  final double to;

  static const double _minHeight = 76;
  static const double _padding = 10;
  static const double _iconSize = 22;
  static const double _nameSize = 12;
  static const double _nameLineHeight = 15;
  static const double _fillOpacity = 0.22;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isOn = to > from;
    final ink = isOn ? colors.onSecondaryContainer : colors.onSurface;
    final fill = colors.primary.withValues(alpha: _fillOpacity);
    return Container(
      constraints: const BoxConstraints(minHeight: _minHeight),
      padding: const EdgeInsets.all(_padding),
      decoration: BoxDecoration(
        color: isOn ? colors.secondaryContainer : colors.surface,
        borderRadius: AppRadii.cardRadius,
      ),
      foregroundDecoration: isOn
          ? BoxDecoration(
              borderRadius: AppRadii.cardRadius,
              gradient: LinearGradient(
                begin: AlignmentDirectional.centerStart,
                end: AlignmentDirectional.centerEnd,
                colors: [
                  fill.withValues(alpha: 0),
                  fill.withValues(alpha: 0),
                  fill,
                  fill,
                  fill.withValues(alpha: 0),
                  fill.withValues(alpha: 0),
                ],
                stops: [0, from, from, to, to, 1],
              ),
            )
          : null,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: _iconSize, color: ink),
          WholeWords(
            child: Text(
              name,
              style: context.appText.caption.copyWith(
                fontSize: _nameSize,
                height: _nameLineHeight / _nameSize,
                fontWeight: FontWeight.w600,
                color: ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Prototype `.tr-snd`.
class _SoundChip extends StatelessWidget {
  const _SoundChip(this.name, {this.isOwn = false});

  final String name;
  final bool isOwn;

  static const double _iconSize = 16;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ink = isOwn ? colors.onSecondaryContainer : colors.onSurface;
    return Container(
      constraints: const BoxConstraints(minHeight: AppSizes.chipHeight),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
      decoration: BoxDecoration(
        color: isOwn ? colors.secondaryContainer : null,
        border: Border.all(color: isOwn ? Colors.transparent : colors.outlineVariant),
        borderRadius: AppRadii.chipRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.xs,
        children: [
          if (isOwn) Icon(AppIcons.person, size: _iconSize, color: ink),
          Flexible(
            child: Text(name, style: context.appText.note.copyWith(color: ink)),
          ),
        ],
      ),
    );
  }
}

/// A song with four chords, the second one playing, and the name of their progression.
class ChordsPicture extends StatelessWidget {
  const ChordsPicture({super.key});

  static const double _coverSize = 40;
  static const int _playing = 1;

  /// The Axis progression in E major, so that a long name (C♯m7) is among them.
  static const List<ChordName> _chords = [
    (root: 'E', rest: ''),
    (root: 'B', rest: ''),
    (root: 'C♯', rest: 'm7'),
    (root: 'A', rest: ''),
  ];
  static const String _numbers = '1-5-6-4';
  static const String _progression = 'axis';
  static const double _numbersSize = 18;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return _Parts([
      const Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.md,
        children: [
          _Cover(_SampleSong.f, size: _coverSize, radius: AppRadii.chip),
          Flexible(child: _SongWords(_SampleSong.f, alignment: CrossAxisAlignment.start)),
        ],
      ),
      // Chords stand in the order they play, also in a right-to-left language.
      Row(
        mainAxisSize: MainAxisSize.min,
        textDirection: TextDirection.ltr,
        spacing: AppSpacing.sm,
        children: [
          for (final (index, chord) in _chords.indexed)
            Flexible(child: _ChordCard(chord, isPlaying: index == _playing)),
        ],
      ),
      _Caption(
        icon: AppIcons.musicNote,
        iconColor: colors.onSurfaceVariant,
        text: l10n.featureTourInstruments(
          l10n.chordsGuitar,
          l10n.chordsPiano,
          l10n.chordsBass,
          l10n.chordsUkulele,
        ),
      ),
      Text.rich(
        _progressionSpan(
          l10n.chordProgressionLine(_numbers, l10n.chordProgressionName(_progression)),
        ),
        textAlign: TextAlign.center,
        style: context.appText.rowTitle.copyWith(
          fontWeight: FontWeight.w400,
          color: colors.onSurface,
        ),
      ),
    ]);
  }

  /// [line] with the numbers as large as the chords view writes them.
  TextSpan _progressionSpan(String line) {
    final start = line.indexOf(_numbers);
    return TextSpan(
      children: [
        TextSpan(text: line.substring(0, start)),
        TextSpan(
          text: _numbers,
          style: AppChordsText.progressionNumbers.copyWith(fontSize: _numbersSize),
        ),
        TextSpan(text: line.substring(start + _numbers.length)),
      ],
    );
  }
}

/// Prototype `.tr-chord`: a chord's name, always on one line.
class _ChordCard extends StatelessWidget {
  const _ChordCard(this.chord, {required this.isPlaying});

  final ChordName chord;
  final bool isPlaying;

  static const double _minWidth = 60;
  static const double _height = 72;
  static const double _playingScale = 1.08;
  static const double _nameSize = 24;
  static const double _longNameSize = 20;
  static const int _longNameFrom = 4;

  bool get _isLong => chord.root.length + chord.rest.length >= _longNameFrom;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Transform.scale(
      scale: isPlaying ? _playingScale : 1,
      child: Container(
        height: _height,
        constraints: const BoxConstraints(minWidth: _minWidth),
        padding: EdgeInsets.symmetric(horizontal: _isLong ? 8 : 10),
        decoration: BoxDecoration(
          color: isPlaying ? colors.primary : colors.surface,
          borderRadius: AppRadii.cardRadius,
          boxShadow: isPlaying ? AppColors.of(context).shadows : null,
        ),
        child: Center(
          widthFactor: 1,
          child: ChordNameText(
            chord,
            size: _isLong ? _longNameSize : _nameSize,
            restShare: 1,
            color: isPlaying ? colors.onPrimary : colors.onSurface,
          ),
        ),
      ),
    );
  }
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
    return _Parts([
      Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.sm,
        children: [
          const _BigCover(_SampleSong.b),
          Text(
            l10n.featureTourMoreLike(_SampleSong.b.title(l10n)),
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
            _SampleSong.a,
            _SampleSong.d,
            _SampleSong.e,
            _SampleSong.f,
          ].indexed)
            _Pop(
              index: index,
              child: SizedBox(
                width: _nearWidth,
                child: Column(
                  spacing: AppSpacing.xs,
                  children: [
                    _Cover(song, size: _nearCover, radius: AppRadii.smallCover),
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
      _Caption(icon: AppIcons.shuffle, text: l10n.featureTourShuffleCaption),
    ]);
  }
}
