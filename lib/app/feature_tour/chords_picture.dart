import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/whole_words.dart';
import '../../data/chords/chord_names.dart';
import '../../data/chords/progression_finder.dart' show SongStretch;
import '../../data/chords/progression_marks.dart';
import '../../features/now_playing/chords/chord_name_text.dart';
import '../../features/now_playing/chords/progression_marks_painters.dart';
import 'tour_picture_parts.dart';

/// A song with four chords, the second one playing, and the card of their progression.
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return TourPictureParts([
      const Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.md,
        children: [
          TourCover(TourSampleSong.f, size: _coverSize, radius: AppRadii.chip),
          Flexible(child: TourSongWords(TourSampleSong.f, alignment: CrossAxisAlignment.start)),
        ],
      ),
      // Chords stand in the order they play, also in a right-to-left language.
      Wrap(
        alignment: WrapAlignment.center,
        textDirection: TextDirection.ltr,
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (final (index, chord) in _chords.indexed)
            _ChordCard(chord, isPlaying: index == _playing),
        ],
      ),
      TourCaption(
        icon: AppIcons.musicNote,
        iconColor: colors.onSurfaceVariant,
        text: l10n.featureTourInstruments(
          l10n.chordsGuitar,
          l10n.chordsPiano,
          l10n.chordsBass,
          l10n.chordsUkulele,
        ),
      ),
      const _ProgressionCard(),
    ]);
  }
}

/// The progression and where the song plays it, as in the sheet "Chord progression" (prototype
/// `.tr-prog`): [ProgressionMarksLine] without a song behind it.
class _ProgressionCard extends StatelessWidget {
  const _ProgressionCard();

  static const String _numbers = '1-5-6-4';
  static const String _progression = 'axis';
  static const double _numbersSize = 18;

  static const Duration _songLength = Duration(minutes: 3, seconds: 40);
  static const List<SongStretch> _places = [
    (start: Duration(seconds: 12), end: Duration(seconds: 36)),
    (start: Duration(seconds: 58), end: Duration(seconds: 82)),
    (start: Duration(seconds: 96), end: Duration(seconds: 108)),
    (start: Duration(seconds: 134), end: Duration(seconds: 158)),
    (start: Duration(seconds: 182), end: Duration(seconds: 210)),
  ];

  /// Between two places, so that the words under the line are those of no place playing.
  static const Duration _position = Duration(seconds: 47);

  static const double _maxWidth = 312;
  static const EdgeInsets _padding = EdgeInsets.fromLTRB(14, 10, 14, 8);
  static const double _lineHeight = 38;
  static const String _noBreakSpace = '\u00A0';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return Container(
      constraints: const BoxConstraints(maxWidth: _maxWidth),
      width: double.infinity,
      padding: _padding,
      decoration: BoxDecoration(color: colors.surface, borderRadius: AppRadii.cardRadius),
      child: Column(
        children: [
          WholeWords(
            child: Text.rich(
              _progressionSpan(
                l10n.chordProgressionLine(_numbers, l10n.chordProgressionName(_progression)),
              ),
              textAlign: TextAlign.center,
              style: context.appText.rowTitle.copyWith(
                fontWeight: FontWeight.w400,
                color: colors.onSurface,
              ),
            ),
          ),
          SizedBox(
            height: _lineHeight,
            child: LayoutBuilder(
              builder: (context, constraints) => _line(context, constraints.maxWidth),
            ),
          ),
          Text(
            l10n.progressionPlaces(_places.length),
            textAlign: TextAlign.center,
            style: AppChordsText.progressionLineEnds.copyWith(color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _line(BuildContext context, double width) {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return Stack(
      fit: StackFit.expand,
      children: [
        CustomPaint(painter: ProgressionRailPainter(color: colors.outline)),
        CustomPaint(
          painter: ProgressionHeadPainter(
            positionMs: AlwaysStoppedAnimation(_position.inMilliseconds),
            lengthMs: _songLength.inMilliseconds,
            isRtl: isRtl,
            color: colors.onSurface,
            edgeColor: colors.surface,
          ),
        ),
        CustomPaint(
          painter: ProgressionMarksPainter(
            geometry: MarkGeometry(
              _places,
              songLength: _songLength,
              width: width,
              minMarkWidth: ProgressionMarksPainter.minMarkWidth,
            ),
            playingIndex: null,
            isRtl: isRtl,
            color: colors.primary,
          ),
        ),
      ],
    );
  }

  /// [line] with the numbers as large as the chords view writes them. The name after them stays in
  /// one piece: at large text it goes to the next line whole, with its dot.
  TextSpan _progressionSpan(String line) {
    final start = line.indexOf(_numbers);
    final name = line.substring(start + _numbers.length).trimLeft();
    return TextSpan(
      children: [
        TextSpan(text: line.substring(0, start)),
        TextSpan(
          text: _numbers,
          style: AppChordsText.progressionNumbers.copyWith(fontSize: _numbersSize),
        ),
        TextSpan(text: ' ${name.replaceAll(' ', _noBreakSpace)}'),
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
