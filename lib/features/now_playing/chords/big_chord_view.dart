import 'package:flutter/material.dart';

import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/chords/chord_shapes.dart';
import 'big_chord_moment.dart';
import 'big_chord_next.dart';
import 'chord_colors.dart';
import 'chord_moment.dart';
import 'chord_shape_view.dart';
import 'chord_strip.dart';
import 'chords_frame.dart';
import 'chords_note.dart';
import 'shown_chords.dart';
import 'song_follower.dart';

/// The style "Big chord" (tonal-chords-big.js): the chord now with its shape, the next one with a
/// count, and the strip of coming chords. Overview › Big letters is the same without shapes.
class BigChordView extends StatelessWidget {
  const BigChordView({super.key, required this.chords, required this.song});

  final ShownChords chords;
  final SongFollower song;

  /// Lower than this, or with large text, the rest scrolls under the chord.
  static const double _compactBelow = 270;

  /// A low phone gets tighter sizes; the wide keys need the room sooner.
  static const double _lowBelow = 350;
  static const double _lowPianoBelow = 430;

  /// Lower than this, the chord scrolls too.
  static const double _scrollsWholeBelow = 220;

  static const double _nowShare = 1.9;
  static const double _nextMinWidth = 108;
  static const double _columnGap = 12;
  static const double _rowGap = 10;
  static const double _lowRowGap = 6;

  static const Widget _note = ChordsNote();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final isLargeText = ChordsNote.isLargeText(context);
      final isLandscape = ChordsRoom.isLandscape(context);
      final isLetters = chords.settings.isOverview;
      final isPiano = _isPiano;
      final height = constraints.maxHeight;
      final isLow = height < (isPiano ? _lowPianoBelow : _lowBelow);
      final sizes = isLandscape
          ? (height < ChordsRoom.lowestLandscapeBelow && !isLargeText
                ? BigChordSizes.lowestLandscape
                : height < ChordsRoom.lowLandscapeBelow && !isLargeText
                ? (isLetters ? BigChordSizes.lowLandscapeLetters : BigChordSizes.lowLandscape)
                : isLetters
                ? BigChordSizes.landscapeLetters
                : BigChordSizes.landscape)
          : isLargeText
          ? (isLetters ? BigChordSizes.largeTextLetters : BigChordSizes.largeText)
          : isLetters
          ? (isLow ? BigChordSizes.lowLetters : BigChordSizes.letters)
          : !isLow
          ? BigChordSizes.normal
          : isPiano
          ? BigChordSizes.lowPiano
          : BigChordSizes.low;
      final strip = ChordStrip(chords: chords, song: song, isLargeText: isLargeText);
      return ValueListenableBuilder<int>(
        valueListenable: song.chordIndex,
        builder: (context, index, _) {
          final parts = BigChordMoment(chords: chords, song: song, index: index, sizes: sizes);
          if (isLandscape) return _landscape(parts, strip, isLargeText: isLargeText);
          if (isLargeText || height < _compactBelow) {
            return _compact(parts, strip, scrollsWhole: height < _scrollsWholeBelow);
          }
          final gap = SizedBox(height: isLow ? _lowRowGap : _rowGap);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isLetters) ...[
                Expanded(child: _side(Center(child: _NowName(parts)))),
                gap,
                _side(
                  LettersNextChordTile(
                    parts,
                    minHeight: isLow
                        ? LettersNextChordTile.lowMinHeight
                        : LettersNextChordTile.usualMinHeight,
                  ),
                ),
              ] else if (isPiano) ...[
                _side(
                  IntrinsicHeight(
                    child: _columns(
                      constraints.maxWidth,
                      now: Center(child: _NowName(parts)),
                      next: NextChordTile(parts, hasShape: !isLow, fillsHeight: false),
                    ),
                  ),
                ),
                gap,
                Expanded(child: _side(_NowShape(parts))),
              ] else
                Expanded(
                  child: _side(
                    _columns(
                      constraints.maxWidth,
                      now: Column(
                        children: [
                          _NowName(parts),
                          ShapeLine(chords: parts.chords, item: parts.item),
                          Expanded(child: _NowShape(parts)),
                        ],
                      ),
                      next: NextChordTile(parts),
                    ),
                  ),
                ),
              gap,
              strip,
              gap,
              _note,
            ],
          );
        },
      );
    },
  );

  bool get _isPiano => !chords.settings.isOverview && chords.instrument == ChordInstrument.piano;

  static Widget _side(Widget child) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide),
    child: child,
  );

  Widget _columns(double width, {required Widget now, required Widget next}) {
    final room = width - 2 * AppSpacing.listSide - _columnGap;
    final nextWidth = room / (_nowShare + 1);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: _columnGap,
      children: [
        Expanded(child: now),
        SizedBox(width: nextWidth < _nextMinWidth ? _nextMinWidth : nextWidth, child: next),
      ],
    );
  }

  static const double _compactShapeWidth = 116;
  static const double _compactShapeHeight = 124;
  static const double _compactKeysHeight = 96;

  Widget _compact(BigChordMoment parts, Widget strip, {required bool scrollsWhole}) {
    final now = _side(
      chords.settings.isOverview
          ? _NowName(parts)
          : _isPiano
          ? Column(
              children: [
                _NowName(parts),
                SizedBox(
                  height: _compactKeysHeight,
                  width: double.infinity,
                  child: _NowShape(parts),
                ),
              ],
            )
          : Row(
              spacing: AppSpacing.sm,
              children: [
                Expanded(
                  child: Column(
                    children: [
                      _NowName(parts),
                      ShapeLine(chords: parts.chords, item: parts.item),
                    ],
                  ),
                ),
                SizedBox(
                  width: _compactShapeWidth,
                  height: _compactShapeHeight,
                  child: _NowShape(parts),
                ),
              ],
            ),
    );
    final rest = [
      _side(WideNextChordTile(parts)),
      const SizedBox(height: _rowGap),
      strip,
      const SizedBox(height: _rowGap),
      _note,
    ];
    const gap = SizedBox(height: AppSpacing.sm);
    return NotificationListener<ScrollNotification>(
      // It scrolls on its own: a drag here never pulls Now playing down.
      onNotification: (_) => true,
      child: scrollsWhole
          ? ListView(padding: EdgeInsets.zero, children: [now, gap, ...rest])
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                now,
                gap,
                Expanded(
                  child: ListView(padding: EdgeInsets.zero, children: rest),
                ),
              ],
            ),
    );
  }

  static const double _landscapeNowShare = 1.6;
  static const double _landscapeKeysShare = 1.5;
  static const double _landscapeGap = 16;
  static const double _soundsBottom = 4;

  /// Now and next across the width, the strip below. On a very low phone the next chord stands on one
  /// line, without its shape: else the note under it would be out of sight. With large text the note gets the whole width under
  /// it: beside the chord it would be out of sight, and Stop with it.
  Widget _landscape(BigChordMoment parts, Widget strip, {required bool isLargeText}) {
    int flex(double share) => (share * 10).round();
    final now = chords.settings.isOverview
        ? Center(child: _NowName(parts))
        : Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: _landscapeGap,
            children: [
              Expanded(
                flex: flex(1),
                child: Stack(
                  children: [
                    Center(child: _NowName(parts)),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: _soundsBottom,
                      child: ShapeLine(chords: parts.chords, item: parts.item),
                    ),
                  ],
                ),
              ),
              Expanded(flex: flex(_isPiano ? _landscapeKeysShare : 1), child: _NowShape(parts)),
            ],
          );
    const gap = SizedBox(height: _lowRowGap);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: _landscapeGap,
              children: [
                Expanded(flex: flex(_landscapeNowShare), child: now),
                Expanded(
                  flex: flex(1),
                  child: ScrollIfNeeded(
                    children: [
                      Expanded(
                        child: parts.sizes == BigChordSizes.lowestLandscape
                            ? LettersNextChordTile(parts, minHeight: 0)
                            : LandscapeNextChordTile(parts),
                      ),
                      if (!isLargeText) ...[gap, _note],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        gap,
        strip,
        if (isLargeText) ...[gap, _note],
      ],
    );
  }
}

class _NowName extends StatelessWidget {
  const _NowName(this.parts);

  final BigChordMoment parts;

  @override
  Widget build(BuildContext context) => ArrivingChord(
    moment: parts,
    child: ItemName(
      chords: parts.chords,
      item: parts.item,
      size: parts.sizes.now,
      height: parts.sizes.nowHeight,
      noChordStyle: parts.chords.settings.isOverview
          ? AppChordsText.bigNoChord
          : AppChordsText.noChord,
      color: ChordColors.of(context).text,
    ),
  );
}

class _NowShape extends StatelessWidget {
  const _NowShape(this.parts);

  final BigChordMoment parts;

  @override
  Widget build(BuildContext context) {
    final shape = HeldShape(chords: parts.chords, item: parts.item, size: ChordShapeSize.large);
    // The keyboard stays still; only its keys change.
    if (parts.chords.instrument == ChordInstrument.piano) return shape;
    return ArrivingChord(moment: parts, child: shape);
  }
}
