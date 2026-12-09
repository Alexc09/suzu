import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import 'build_on_change.dart';
import 'chord_colors.dart';
import 'chord_strip_block.dart';
import 'chords_now_button.dart';
import 'look_ahead.dart';
import 'shown_chords.dart';
import 'song_follower.dart';

/// The coming chords, a block for each, as wide as it is long. It glides under a fixed line that
/// marks "now". A sideways drag looks ahead and does not move the song; while the song plays it goes
/// back by itself, paused it stays until Now, a tap or play.
class ChordStrip extends StatefulWidget {
  const ChordStrip({super.key, required this.chords, required this.song, this.isLargeText = false});

  final ShownChords chords;
  final SongFollower song;
  final bool isLargeText;

  static const double height = 72;

  @override
  State<ChordStrip> createState() => _ChordStripState();
}

class _ChordStripState extends State<ChordStrip> with TickerProviderStateMixin {
  static const double _lineX = 64;
  static const double _lineWidth = 3;
  static const double _lineHalo = 2;
  static const double _blocksTop = 4;
  static const double _beatWidth = 48;
  static const double _largeTextBeatWidth = 72;
  static const double _nowButtonTop = 12;

  /// Blocks are built this many beats at a time, with as many spare on both sides.
  static const int _beatsAtATime = 16;

  /// A flick keeps this share of its speed each second (the prototype's fall by e every 220 ms).
  static final double _flickDrag = exp(-1 / 0.22);
  static const double _flickStopSpeed = 20;

  late final LookAhead _look = LookAhead(
    vsync: this,
    isPlaying: _song.isPlaying,
    nowPlace: () => _nowX,
    lastPlace: () => _endX,
    isMotionReduced: () => AppMotion.isReduced(context),
  );

  SongFollower get _song => widget.song;
  double get _beatPx => widget.isLargeText ? _largeTextBeatWidth : _beatWidth;
  double get _nowX => widget.chords.timeline.beatAt(_song.position.value) * _beatPx;
  double get _x => _look.shownPlace;
  double get _endX => widget.chords.timeline.beatCount * _beatPx;

  late final Listenable _movement = Listenable.merge([_song.position, _look.place]);

  @override
  void initState() {
    super.initState();
    final timeline = widget.chords.timeline;
    if (_song.takeLookedAtBefore() case final before?) {
      _look.startAt(timeline.beatAt(before) * _beatPx);
    }
    _song.lookedAt = () => switch (_look.place.value) {
      final place? when !_look.isGoingBack => timeline.timeAtBeat(place / _beatPx),
      _ => null,
    };
  }

  @override
  void dispose() {
    _look.dispose();
    super.dispose();
  }

  void _onDragEnd(double speed) => _look.release(
    flick: speed.abs() > _flickStopSpeed && !AppMotion.isReduced(context)
        ? FrictionSimulation(
            _flickDrag,
            _x,
            -speed,
            tolerance: const Tolerance(velocity: _flickStopSpeed),
          )
        : null,
  );

  void _jumpTo(int index) {
    _look.goBack();
    _song.jumpTo(widget.chords.timeline.items[index]);
  }

  @override
  Widget build(BuildContext context) {
    final colors = ChordColors.of(context);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: AppLocalizations.of(context).chordsComing,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: (_) => _look.hold(),
          onHorizontalDragUpdate: (details) => _look.moveTo(_x - details.delta.dx),
          onHorizontalDragEnd: (details) => _onDragEnd(details.velocity.pixelsPerSecond.dx),
          onHorizontalDragCancel: () => _onDragEnd(0),
          child: SizedBox(
            height: ChordStrip.height,
            child: ClipRect(
              child: RepaintBoundary(
                child: LayoutBuilder(
                  builder: (context, constraints) => Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _BeatMarksPainter(
                            offsetX: () => _lineX - _x,
                            beatWidth: _beatPx,
                            color: colors.beatMark,
                            repaint: _movement,
                          ),
                        ),
                      ),
                      Positioned.fill(top: _blocksTop, child: _blocks(constraints.maxWidth)),
                      _line(context),
                      _nowButton(context),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _blocks(double width) => OverflowBox(
    alignment: Alignment.topLeft,
    minWidth: 0,
    maxWidth: double.infinity,
    child: AnimatedBuilder(
      animation: _movement,
      builder: (context, blocks) =>
          Transform.translate(offset: Offset(_lineX - _x, 0), child: blocks),
      child: SizedBox(
        width: _endX + width,
        height: ChordStripBlock.height,
        child: BuildOnChange(
          listenable: _movement,
          valueOf: () => _x ~/ (_beatsAtATime * _beatPx),
          builder: (context, part) => ValueListenableBuilder<int>(
            valueListenable: _song.chordIndex,
            builder: (context, current, _) => Stack(
              children: [
                for (final (index, item) in widget.chords.timeline.items.indexed)
                  if (item.endBeat > (part - 1) * _beatsAtATime &&
                      item.startBeat < (part + 2) * _beatsAtATime + width / _beatPx)
                    Positioned(
                      key: ValueKey(index),
                      left: item.startBeat * _beatPx,
                      width: item.beats * _beatPx,
                      top: 0,
                      height: ChordStripBlock.height,
                      child: ChordStripBlock(
                        item: item,
                        names: widget.chords.namesOf(item),
                        place: index == current
                            ? ChordStripPlace.now
                            : index < current
                            ? ChordStripPlace.past
                            : ChordStripPlace.coming,
                        isLargeText: widget.isLargeText,
                        passedX: () => _nowX - item.startBeat * _beatPx,
                        position: _song.position,
                        onTap: () => _jumpTo(index),
                      ),
                    ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _line(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Positioned(
      left: -_lineWidth / 2,
      top: 0,
      bottom: 0,
      width: _lineWidth,
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _movement,
          builder: (context, line) =>
              Transform.translate(offset: Offset(_lineX + _nowX - _x, 0), child: line),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.onSurface,
              borderRadius: BorderRadius.circular(_lineWidth),
              boxShadow: [BoxShadow(color: scheme.surface, spreadRadius: _lineHalo)],
            ),
          ),
        ),
      ),
    );
  }

  /// −1: the song is further left, 1: further right, 0: it shows.
  int get _nowDirection {
    final away = _x - _nowX;
    if (_look.isGoingBack || away.abs() <= _beatPx) return 0;
    return away > 0 ? -1 : 1;
  }

  Widget _nowButton(BuildContext context) => Positioned(
    right: AppSpacing.listSide,
    top: 0,
    bottom: 0,
    child: BuildOnChange(
      listenable: _movement,
      valueOf: () => _nowDirection,
      builder: (context, direction) => direction == 0
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.only(top: _nowButtonTop - AppSpacing.xs),
              child: Align(
                alignment: Alignment.topCenter,
                widthFactor: 1,
                child: ChordsNowButton(
                  icon: direction < 0 ? AppIcons.arrowBack : AppIcons.arrowForward,
                  onPressed: _look.goBack,
                ),
              ),
            ),
    ),
  );
}

/// A short line for each beat under the blocks.
class _BeatMarksPainter extends CustomPainter {
  const _BeatMarksPainter({
    required this.offsetX,
    required this.beatWidth,
    required this.color,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final ValueGetter<double> offsetX;
  final double beatWidth;
  final Color color;

  static const double _width = 2;
  static const double _height = 5;
  static const double _bottom = 2;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final top = size.height - _bottom - _height;
    for (var x = offsetX() % beatWidth; x < size.width; x += beatWidth) {
      canvas.drawRect(Rect.fromLTWH(x, top, _width, _height), paint);
    }
  }

  @override
  bool shouldRepaint(_BeatMarksPainter oldDelegate) =>
      oldDelegate.beatWidth != beatWidth || oldDelegate.color != color;
}
