import 'package:flutter/material.dart';

import '../../../core/format/duration_format.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/pressable.dart';
import '../../../data/chords/chord_shapes.dart';
import '../../../data/chords/chord_timeline.dart';
import 'chord_colors.dart';
import 'chord_name_text.dart';
import 'chord_shape_view.dart';
import 'chord_strip.dart';
import 'chords_note.dart';
import 'next_chord_count.dart';
import 'shown_chords.dart';
import 'song_follower.dart';

/// The style "Big chord" (tonal-chords-big.js): the chord now with its shape, the next one with a
/// count, and the strip of coming chords.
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
      final isPiano = chords.instrument == ChordInstrument.piano;
      final height = constraints.maxHeight;
      final isLow = height < (isPiano ? _lowPianoBelow : _lowBelow);
      final sizes = isLargeText
          ? _Sizes.largeText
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
          if (isLargeText || height < _compactBelow) {
            return _compact(parts, strip, scrollsWhole: height < _scrollsWholeBelow);
          }
          final gap = SizedBox(height: isLow ? _lowRowGap : _rowGap);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isPiano) ...[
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
                          _SoundsLike(parts),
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
    final isPiano = chords.instrument == ChordInstrument.piano;
    final now = _side(
      isPiano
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
                Expanded(child: Column(children: [_NowName(parts), _SoundsLike(parts)])),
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
}

/// Sizes of the names, and of the next chord's tile.
enum _Sizes {
  normal(now: 96, nowHeight: 104, next: 44, nextHeight: 48),
  low(now: 80, nowHeight: 84, next: 44, nextHeight: 48),
  lowPiano(now: 80, nowHeight: 84, next: 32, nextHeight: 34, isNextTight: true),
  largeText(now: 112, nowHeight: 122, next: 56, nextHeight: 60);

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

/// What the parts of the view show at one moment.
class _Parts {
  const _Parts({
    required this.chords,
    required this.song,
    required this.index,
    required this.sizes,
  });

  final ShownChords chords;
  final SongFollower song;
  final int index;
  final _Sizes sizes;

  TimelineChord get item => chords.timeline.items[index];
  TimelineChord? get next => chords.timeline.nextOf(index);
}

/// The chord's name, or "No chord".
class _Name extends StatelessWidget {
  const _Name({
    required this.parts,
    required this.item,
    required this.size,
    required this.height,
    required this.noChordStyle,
    required this.color,
    this.alignment = Alignment.center,
  });

  final _Parts parts;
  final TimelineChord item;
  final double size;
  final double height;
  final TextStyle noChordStyle;
  final Color color;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final name = parts.chords.nameOf(item);
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Align(
        alignment: alignment,
        child: name == null
            ? FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  AppLocalizations.of(context).chordsNoChord,
                  style: noChordStyle.copyWith(color: ChordColors.of(context).pale),
                ),
              )
            : ChordNameText(name, size: size, color: color, alignment: alignment),
      ),
    );
  }
}

class _NowName extends StatelessWidget {
  const _NowName(this.parts);

  final _Parts parts;

  @override
  Widget build(BuildContext context) => _Arriving(
    parts: parts,
    child: _Name(
      parts: parts,
      item: parts.item,
      size: parts.sizes.now,
      height: parts.sizes.nowHeight,
      noChordStyle: AppChordsText.noChord,
      color: ChordColors.of(context).text,
    ),
  );
}

class _NowShape extends StatelessWidget {
  const _NowShape(this.parts);

  final _Parts parts;

  @override
  Widget build(BuildContext context) =>
      _Arriving(parts: parts, child: _shapeOf(parts, parts.item, ChordShapeSize.large));
}

Widget _shapeOf(_Parts parts, TimelineChord item, ChordShapeSize size) {
  final held = parts.chords.heldOf(item);
  if (held == null) return const SizedBox.expand();
  return ChordShapeView(
    chord: held,
    chordKey: parts.chords.key,
    instrument: parts.chords.instrument,
    isLeftHanded: parts.chords.isLeftHanded,
    size: size,
  );
}

/// With a capo: "sounds like D".
class _SoundsLike extends StatelessWidget {
  const _SoundsLike(this.parts);

  final _Parts parts;

  @override
  Widget build(BuildContext context) {
    final heard = parts.chords.heardNameOf(parts.item);
    if (heard == null) return const SizedBox.shrink();
    final text = AppLocalizations.of(context).chordsSoundsLike(heard);
    final color = ChordColors.of(context).pale;
    final size = MediaQuery.textScalerOf(context).scale(AppChordsText.soundsLike.fontSize!);
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          children: chordTextSpans(text, size: size, color: color),
        ),
        style: AppChordsText.soundsLike.copyWith(color: color, fontSize: size),
        textScaler: TextScaler.noScaling,
        textAlign: TextAlign.center,
      ),
    );
  }
}

/// A new chord comes in from the right. Quick changes just swap.
class _Arriving extends StatefulWidget {
  const _Arriving({required this.parts, required this.child});

  final _Parts parts;
  final Widget child;

  @override
  State<_Arriving> createState() => _ArrivingState();
}

class _ArrivingState extends State<_Arriving> with SingleTickerProviderStateMixin {
  static const double _fromRight = 14;
  static const double _fromOpacity = 0.3;

  /// No motion if either chord is shorter than this.
  static const double _calmBeats = 2;

  late final AnimationController _arrival = AnimationController(
    vsync: this,
    duration: AppMotion.chordChange,
    value: 1,
  );

  @override
  void didUpdateWidget(_Arriving oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.parts.index == widget.parts.index) return;
    final isCalm =
        oldWidget.parts.item.beats >= _calmBeats && widget.parts.item.beats >= _calmBeats;
    if (isCalm && !AppMotion.isReduced(context)) {
      _arrival.forward(from: 0);
    } else {
      _arrival.value = 1;
    }
  }

  @override
  void dispose() {
    _arrival.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _arrival,
    builder: (context, child) {
      final share = Curves.easeOut.transform(_arrival.value);
      return Transform.translate(
        offset: Offset(_fromRight * (1 - share), 0),
        child: Opacity(opacity: _fromOpacity + (1 - _fromOpacity) * share, child: child),
      );
    },
    child: widget.child,
  );
}

/// The tile of the next chord; a tap jumps there. At the end of the song only words.
class _NextFrame extends StatelessWidget {
  const _NextFrame({required this.parts, required this.padding, required this.child});

  final _Parts parts;
  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final next = parts.next;
    if (next == null) {
      return Center(
        child: NextChordCount(
          timeline: parts.chords.timeline,
          song: parts.song,
          index: parts.index,
        ),
      );
    }
    final l10n = AppLocalizations.of(context);
    final name = parts.chords.nameOf(next);
    final spoken = name == null ? l10n.chordsNoChord : name.root + name.rest;
    return Semantics(
      button: true,
      label:
          '${l10n.chordsNext}: '
          '${l10n.chordsJumpTo(spoken, formatSongDuration(next.chord.start))}',
      onTap: () => parts.song.jumpTo(next),
      excludeSemantics: true,
      child: Pressable(
        onTap: () => parts.song.jumpTo(next),
        borderRadius: AppRadii.cardRadius,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: ChordColors.of(context).tile,
            borderRadius: AppRadii.cardRadius,
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class _NextName extends StatelessWidget {
  const _NextName(this.parts, {this.alignment = Alignment.center});

  final _Parts parts;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => _Name(
    parts: parts,
    item: parts.next!,
    size: parts.sizes.next,
    height: parts.sizes.nextHeight,
    noChordStyle: AppChordsText.nextNoChord,
    color: ChordColors.of(context).pale,
    alignment: alignment,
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
    final next = parts.next;
    final isTight = parts.sizes.isNextTight;
    final small = AppChordsText.note;
    return _NextFrame(
      parts: parts,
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
                        child: _shapeOf(parts, next, ChordShapeSize.small),
                      ),
                    ),
                  )
                else if (hasShape)
                  SizedBox(
                    height: _keysHeight,
                    width: double.infinity,
                    child: _shapeOf(parts, next, ChordShapeSize.small),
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
    return _NextFrame(
      parts: parts,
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
                      Text(
                        AppLocalizations.of(context).chordsNext,
                        style: AppChordsText.label.copyWith(color: ChordColors.of(context).pale),
                      ),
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
                SizedBox(
                  width: _shapeWidth,
                  height: _shapeHeight,
                  child: _shapeOf(parts, next, ChordShapeSize.small),
                ),
              ],
            ),
    );
  }
}
