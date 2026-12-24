import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/chords/chord_shapes.dart';
import 'chord_colors.dart';
import 'chord_moment.dart';
import 'chord_shape_view.dart';
import 'chord_strip.dart';
import 'chords_frame.dart';
import 'chords_note.dart';
import 'next_chord_count.dart';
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
          ? (height < _lowestLandscapeBelow && !isLargeText
                ? _Sizes.lowestLandscape
                : height < ChordsRoom.lowLandscapeBelow && !isLargeText
                ? (isLetters ? _Sizes.lowLandscapeLetters : _Sizes.lowLandscape)
                : isLetters
                ? _Sizes.landscapeLetters
                : _Sizes.landscape)
          : isLargeText
          ? (isLetters ? _Sizes.largeTextLetters : _Sizes.largeText)
          : isLetters
          ? (isLow ? _Sizes.lowLetters : _Sizes.letters)
          : !isLow
          ? _Sizes.normal
          : isPiano
          ? _Sizes.lowPiano
          : _Sizes.low;
      final strip = ChordStrip(chords: chords, song: song, isLargeText: isLargeText);
      return ValueListenableBuilder<int>(
        valueListenable: song.chordIndex,
        builder: (context, index, _) {
          final parts = _Parts(chords: chords, song: song, index: index, sizes: sizes);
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
                  _LettersNextTile(
                    parts,
                    minHeight: isLow
                        ? _LettersNextTile.lowMinHeight
                        : _LettersNextTile.usualMinHeight,
                  ),
                ),
              ] else if (isPiano) ...[
                _side(
                  IntrinsicHeight(
                    child: _columns(
                      constraints.maxWidth,
                      now: Center(child: _NowName(parts)),
                      next: _NextTile(parts, hasShape: !isLow, fillsHeight: false),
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
                      next: _NextTile(parts),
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

  Widget _compact(_Parts parts, Widget strip, {required bool scrollsWhole}) {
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
      _side(_WideNextTile(parts)),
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

  /// Lower than this the next chord stands on one line, without its shape: else the note under it
  /// would be out of sight.
  static const double _lowestLandscapeBelow = 216;

  /// Now and next across the width, the strip below. With large text the note gets the whole width under
  /// it: beside the chord it would be out of sight, and Stop with it.
  Widget _landscape(_Parts parts, Widget strip, {required bool isLargeText}) {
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
                        child: parts.sizes == _Sizes.lowestLandscape
                            ? _LettersNextTile(parts, minHeight: 0)
                            : _LandscapeNextTile(parts),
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

/// Sizes of the names, and of the next chord's tile.
enum _Sizes {
  normal(now: 96, nowHeight: 104, next: 44, nextHeight: 48),
  low(now: 80, nowHeight: 84, next: 44, nextHeight: 48),
  lowPiano(now: 80, nowHeight: 84, next: 32, nextHeight: 34, isNextTight: true),
  largeText(now: 112, nowHeight: 122, next: 56, nextHeight: 60),
  letters(now: 144, nowHeight: 156, next: 64, nextHeight: 70),
  lowLetters(now: 104, nowHeight: 113, next: 64, nextHeight: 70),
  largeTextLetters(now: 120, nowHeight: 130, next: 56, nextHeight: 60),
  landscape(now: 96, nowHeight: 104, next: 56, nextHeight: 60),
  lowLandscape(now: 96, nowHeight: 104, next: 44, nextHeight: 48, isNextTight: true),
  lowestLandscape(now: 80, nowHeight: 84, next: 44, nextHeight: 48),
  landscapeLetters(now: 144, nowHeight: 156, next: 56, nextHeight: 60),
  lowLandscapeLetters(now: 144, nowHeight: 156, next: 44, nextHeight: 48, isNextTight: true);

  const _Sizes({
    required this.now,
    required this.nowHeight,
    required this.next,
    required this.nextHeight,
    this.isNextTight = false,
  });

  final double now;
  final double nowHeight;
  final double next;
  final double nextHeight;
  final bool isNextTight;
}

/// What the parts of this view show at one moment, and how large.
class _Parts extends ChordMoment {
  const _Parts({
    required super.chords,
    required super.song,
    required super.index,
    required this.sizes,
  });

  final _Sizes sizes;
}

class _NowName extends StatelessWidget {
  const _NowName(this.parts);

  final _Parts parts;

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

  final _Parts parts;

  @override
  Widget build(BuildContext context) {
    final shape = HeldShape(chords: parts.chords, item: parts.item, size: ChordShapeSize.large);
    // The keyboard stays still; only its keys change.
    if (parts.chords.instrument == ChordInstrument.piano) return shape;
    return ArrivingChord(moment: parts, child: shape);
  }
}

class _NextName extends StatelessWidget {
  const _NextName(this.parts, {this.alignment = Alignment.center});

  final _Parts parts;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => ItemName(
    chords: parts.chords,
    item: parts.next!,
    size: parts.sizes.next,
    height: parts.sizes.nextHeight,
    noChordStyle: AppChordsText.nextNoChord,
    color: ChordColors.of(context).pale,
    alignment: alignment,
    canShorten: true,
  );
}

class _NextTile extends StatelessWidget {
  const _NextTile(this.parts, {this.hasShape = true, this.fillsHeight = true});

  final _Parts parts;
  final bool hasShape;

  /// False beside the piano's name: as high as its parts.
  final bool fillsHeight;

  static const double _shapeMaxHeight = 130;
  static const double _keysHeight = 32;
  static const EdgeInsets _padding = EdgeInsets.symmetric(vertical: 10, horizontal: 8);
  static const EdgeInsets _tightPadding = EdgeInsets.symmetric(vertical: 6, horizontal: 8);
  static const double _tightCountGap = 2;

  @override
  Widget build(BuildContext context) {
    final tile = _tile(context);
    final first = _Parts(chords: parts.chords, song: parts.song, index: 0, sizes: parts.sizes);
    if (fillsHeight || parts.next != null || first.next == null) return tile;
    // At the end of the song the tile keeps its height, so that the keys below don't move.
    return Stack(
      alignment: Alignment.center,
      children: [
        Visibility.maintain(
          visible: false,
          child: _NextTile(first, hasShape: hasShape, fillsHeight: false),
        ),
        tile,
      ],
    );
  }

  Widget _tile(BuildContext context) {
    final next = parts.next;
    final isTight = parts.sizes.isNextTight;
    final small = AppChordsText.note;
    return NextChordFrame(
      moment: parts,
      padding: isTight ? _tightPadding : _padding,
      child: next == null
          ? const SizedBox.shrink()
          : Column(
              mainAxisSize: fillsHeight ? MainAxisSize.max : MainAxisSize.min,
              spacing: isTight ? 1 : AppSpacing.xs,
              children: [
                Text(
                  AppLocalizations.of(context).chordsNext,
                  style: (isTight ? small : AppChordsText.label).copyWith(
                    color: ChordColors.of(context).pale,
                  ),
                ),
                _NextName(parts),
                if (fillsHeight)
                  Expanded(
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: _shapeMaxHeight),
                        child: HeldShape(
                          chords: parts.chords,
                          item: next,
                          size: ChordShapeSize.small,
                        ),
                      ),
                    ),
                  )
                else if (hasShape)
                  SizedBox(
                    height: _keysHeight,
                    width: double.infinity,
                    child: HeldShape(chords: parts.chords, item: next, size: ChordShapeSize.small),
                  ),
                NextChordCount(
                  timeline: parts.chords.timeline,
                  song: parts.song,
                  index: parts.index,
                  gap: isTight ? _tightCountGap : 6,
                  style: isTight ? small.copyWith(fontWeight: FontWeight.w600) : null,
                ),
              ],
            ),
    );
  }
}

/// With large text: the next chord across the width.
class _WideNextTile extends StatelessWidget {
  const _WideNextTile(this.parts);

  final _Parts parts;

  static const double _shapeWidth = 64;
  static const double _shapeHeight = 76;
  static const double _gap = 10;

  @override
  Widget build(BuildContext context) {
    final next = parts.next;
    return NextChordFrame(
      moment: parts,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm, horizontal: AppSpacing.md),
      child: next == null
          ? const SizedBox.shrink()
          : Row(
              spacing: _gap,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _NextLabel(),
                      _NextName(parts, alignment: Alignment.centerLeft),
                    ],
                  ),
                ),
                Flexible(
                  child: NextChordCount(
                    timeline: parts.chords.timeline,
                    song: parts.song,
                    index: parts.index,
                  ),
                ),
                if (!parts.chords.settings.isOverview)
                  SizedBox(
                    width: _shapeWidth,
                    height: _shapeHeight,
                    child: HeldShape(chords: parts.chords, item: next, size: ChordShapeSize.small),
                  ),
              ],
            ),
    );
  }
}

/// Big letters: the next chord across the width, in large letters too. Also in landscape on a very low
/// phone.
class _LettersNextTile extends StatelessWidget {
  const _LettersNextTile(this.parts, {required this.minHeight});

  final _Parts parts;
  final double minHeight;

  static const double usualMinHeight = 88;
  static const double lowMinHeight = 64;
  static const double _gap = 12;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(minHeight: minHeight),
    child: NextChordFrame(
      moment: parts,
      padding: EdgeInsets.symmetric(
        vertical: minHeight < usualMinHeight ? AppSpacing.xs : AppSpacing.sm,
        horizontal: AppSpacing.lg,
      ),
      child: parts.next == null
          ? const SizedBox.shrink()
          : Row(
              spacing: _gap,
              children: [
                const _NextLabel(),
                Expanded(child: _NextName(parts, alignment: Alignment.centerLeft)),
                NextChordCount(
                  timeline: parts.chords.timeline,
                  song: parts.song,
                  index: parts.index,
                ),
              ],
            ),
    ),
  );
}

/// Landscape: the words at the left, the shape at the right.
class _LandscapeNextTile extends StatelessWidget {
  const _LandscapeNextTile(this.parts);

  final _Parts parts;

  static const double _gap = 12;

  @override
  Widget build(BuildContext context) {
    final next = parts.next;
    return NextChordFrame(
      moment: parts,
      padding: EdgeInsets.symmetric(
        vertical: parts.sizes.isNextTight ? AppSpacing.xs : AppSpacing.sm,
        horizontal: AppSpacing.lg,
      ),
      child: next == null
          ? const SizedBox.shrink()
          : Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: _gap,
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const _NextLabel(),
                      _NextName(parts),
                      NextChordCount(
                        timeline: parts.chords.timeline,
                        song: parts.song,
                        index: parts.index,
                      ),
                    ],
                  ),
                ),
                if (!parts.chords.settings.isOverview)
                  Expanded(
                    child: HeldShape(chords: parts.chords, item: next, size: ChordShapeSize.small),
                  ),
              ],
            ),
    );
  }
}

class _NextLabel extends StatelessWidget {
  const _NextLabel();

  @override
  Widget build(BuildContext context) => Text(
    AppLocalizations.of(context).chordsNext,
    style: AppChordsText.label.copyWith(color: ChordColors.of(context).pale),
  );
}
