import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/widgets/pill_button.dart';
import 'chord_colors.dart';
import 'chord_strip_block.dart';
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

  /// Where the strip stands, from the song's start, while it does not follow the song.
  final ValueNotifier<double?> _lookX = ValueNotifier(null);
  late final AnimationController _flick = AnimationController.unbounded(vsync: this)
    ..addListener(_onFlick);
  late final AnimationController _goBack =
      AnimationController(vsync: this, duration: AppMotion.chordsGoBack)
        ..addListener(_onGoBack)
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed) _lookX.value = null;
        });
  double _goBackFrom = 0;
  Timer? _goBackTimer;
  bool _isDragged = false;

  SongFollower get _song => widget.song;
  double get _beatPx => widget.isLargeText ? _largeTextBeatWidth : _beatWidth;
  double get _nowX => widget.chords.timeline.beatAt(_song.position.value) * _beatPx;
  double get _x => _lookX.value ?? _nowX;
  double get _endX => widget.chords.timeline.beatCount * _beatPx;

  late final Listenable _movement = Listenable.merge([_song.position, _lookX]);

  @override
  void initState() {
    super.initState();
    _song.isPlaying.addListener(_goBackSoon);
  }

  @override
  void dispose() {
    _song.isPlaying.removeListener(_goBackSoon);
    _goBackTimer?.cancel();
    _flick.dispose();
    _goBack.dispose();
    _lookX.dispose();
    super.dispose();
  }

  void _onFlick() {
    if (_flick.isAnimating) _lookX.value = _flick.value.clamp(0, _endX);
  }

  /// The song moves on meanwhile, so the way back ends where it is then.
  void _onGoBack() {
    if (!_goBack.isAnimating) return;
    final share = Curves.easeOutCubic.transform(_goBack.value);
    _lookX.value = _goBackFrom + (_nowX - _goBackFrom) * share;
  }

  void _stop() {
    _goBackTimer?.cancel();
    _flick.stop();
    _goBack.stop();
  }

  void _follow() {
    _goBackFrom = _x;
    _stop();
    if (AppMotion.isReduced(context)) {
      _lookX.value = null;
    } else {
      _lookX.value = _goBackFrom;
      _goBack.forward(from: 0);
    }
  }

  void _goBackSoon() {
    _goBackTimer?.cancel();
    if (_lookX.value == null || _isDragged || _goBack.isAnimating || !_song.isPlaying.value) return;
    _goBackTimer = Timer(AppMotion.chordsLookAhead, _follow);
  }

  void _onDragStart(DragStartDetails _) {
    final from = _x;
    _stop();
    _isDragged = true;
    _lookX.value = from;
  }

  void _onDragUpdate(DragUpdateDetails details) =>
      _lookX.value = (_x - details.delta.dx).clamp(0, _endX);

  void _onDragEnd(double speed) {
    _isDragged = false;
    if (speed.abs() > _flickStopSpeed && !AppMotion.isReduced(context)) {
      _flick.animateWith(
        FrictionSimulation(
          _flickDrag,
          _x,
          -speed,
          tolerance: const Tolerance(velocity: _flickStopSpeed),
        ),
      );
    }
    _goBackSoon();
  }

  void _jumpTo(int index) {
    _follow();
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
          onHorizontalDragStart: _onDragStart,
          onHorizontalDragUpdate: _onDragUpdate,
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
        child: _OnChange(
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
                        name: widget.chords.nameOf(item),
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
    if (_goBack.isAnimating || away.abs() <= _beatPx) return 0;
    return away > 0 ? -1 : 1;
  }

  Widget _nowButton(BuildContext context) => Positioned(
    right: AppSpacing.listSide,
    top: 0,
    bottom: 0,
    child: _OnChange(
      listenable: _movement,
      valueOf: () => _nowDirection,
      builder: (context, direction) => direction == 0
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.only(top: _nowButtonTop - AppSpacing.xs),
              child: Align(
                alignment: Alignment.topCenter,
                widthFactor: 1,
                child: PillButton(
                  label: AppLocalizations.of(context).chordsNow,
                  icon: direction < 0 ? AppIcons.arrowBack : AppIcons.arrowForward,
                  isSmall: true,
                  onPressed: _follow,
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

/// Builds when [valueOf] gives something new, not each time [listenable] speaks.
class _OnChange extends StatefulWidget {
  const _OnChange({required this.listenable, required this.valueOf, required this.builder});

  final Listenable listenable;
  final ValueGetter<int> valueOf;
  final Widget Function(BuildContext context, int value) builder;

  @override
  State<_OnChange> createState() => _OnChangeState();
}

class _OnChangeState extends State<_OnChange> {
  late int _value = widget.valueOf();

  @override
  void initState() {
    super.initState();
    widget.listenable.addListener(_check);
  }

  @override
  void didUpdateWidget(_OnChange oldWidget) {
    super.didUpdateWidget(oldWidget);
    _value = widget.valueOf();
  }

  @override
  void dispose() {
    widget.listenable.removeListener(_check);
    super.dispose();
  }

  void _check() {
    final value = widget.valueOf();
    if (value != _value) setState(() => _value = value);
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _value);
}
