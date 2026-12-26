import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_motion.dart';
import '../bubbles/bubble_tuning.dart';
import '../layout/song_spots.dart';
import '../layout/town_layout.dart' show TownTree;
import '../layout/town_tuning.dart';
import 'covers_touch.dart';
import 'ground_painter.dart';
import 'ground_trees.dart';
import 'inside_motion.dart';
import 'inside_song.dart';
import 'round_button.dart';

/// Room round the oval the covers stay in. The ground is drawn a little bigger than that oval.
const _sideRoom = 14.0;
const _bottomRoom = 26.0;
const _groundPastSides = 16.0;
const _groundPastEnds = 14.0;
const _groundLift = 6.0;
const _signDrop = 4.0;

/// After a pause (page covered, app in the back) the covers go on from where they were.
const _longestFrame = Duration(milliseconds: 50);

/// Inside a neighbourhood of the music map: its most played songs as round covers that float on a
/// patch of ground, and "and N more" for the rest. A cover can be dragged, and the others make
/// room; a drag never counts as a tap. It fills the room it gets. It plays nothing itself: it only
/// calls [onSongTap], [onMoreTap] and [onGroundTap].
class InsideView extends StatefulWidget {
  const InsideView({
    super.key,
    required this.songs,
    required this.seed,
    required this.colors,
    required this.onSongTap,
    required this.onMoreTap,
    this.onGroundTap,
    this.currentSongId,
    this.isPlaying = true,
    this.sign,
    this.signHeight = 46,
    this.bubbles = const BubbleTuning(),
  });

  /// All songs of the neighbourhood. Pass a new list when something changed.
  final List<InsideSong> songs;

  /// The song playing, also when it is not in this neighbourhood; false [isPlaying] = paused.
  final int? currentSongId;
  final bool isPlaying;

  /// Fixed for each neighbourhood, so that it always looks the same (`stableHash` of its name).
  final int seed;
  final InsideColors colors;

  /// Null: a cover only says which song it is.
  final ValueChanged<InsideSong>? onSongTap;

  /// Null: "and N more" only says how many there are.
  final VoidCallback? onMoreTap;

  /// A tap beside the covers. Never the end of a drag.
  final VoidCallback? onGroundTap;

  /// The neighbourhood's name sign, at the top of the ground, and the room kept for it.
  final Widget? sign;
  final double signHeight;

  /// How dragged covers move. Its gap is also kept by the usual layout.
  final BubbleTuning bubbles;

  @override
  State<InsideView> createState() => _InsideViewState();
}

/// Everything the usual layout depends on, apart from the songs.
typedef _LayoutKey = ({
  Size size,
  int seed,
  double signHeight,
  TextScaler textScaler,
  BubbleTuning bubbles,
});

class _InsideViewState extends State<InsideView> with SingleTickerProviderStateMixin {
  /// Runs while something must move on every frame of the display…
  late final Ticker _ticker = createTicker(_onTick);

  /// …and this while the covers only float: a Ticker would draw up to 120 frames a second.
  Timer? _floating;
  late final AppLifecycleListener _lifecycle;
  Duration _lastTick = Duration.zero;
  final GlobalKey _covers = GlobalKey();

  _LayoutKey? _key;
  late InsideMotion _motion;
  late Rect _ground;
  late List<TownTree> _trees;
  late HoodSpots _spots;
  int _hidden = 0;

  /// What the spots were given out for.
  List<InsideSong>? _arranged;
  int? _arrangedCurrent;

  /// The song on each spot. A song that is gone keeps its last cover until its spot is given away.
  List<InsideSong> _shown = const [];

  /// The button built as the dragged one.
  int? _dragged;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onStateChange: (_) => _syncClock());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_key != null) {
      _motion.reduceMotion = AppMotion.isReduced(context);
      _markPlacesChanged();
    }
    _syncClock();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _floating?.cancel();
    _ticker.dispose();
    if (_key != null) _motion.dispose();
    super.dispose();
  }

  /// Starts, changes or stops the clock. Time goes on from where it was, so nothing jumps.
  void _syncClock() {
    final shouldRun =
        !AppMotion.isReduced(context) &&
        TickerMode.valuesOf(context).enabled &&
        SchedulerBinding.instance.framesEnabled;
    final onEveryFrame = shouldRun && (_key == null || _motion.needsEveryFrame);
    if (shouldRun && !onEveryFrame) {
      _floating ??= Timer.periodic(AppMotion.mapFrame, (_) => _advance(AppMotion.mapFrame));
    } else {
      _floating?.cancel();
      _floating = null;
    }
    if (onEveryFrame == _ticker.isActive) return;
    if (!onEveryFrame) return _ticker.stop();
    _lastTick = Duration.zero;
    _ticker.start();
  }

  void _onTick(Duration elapsed) {
    final passed = elapsed - _lastTick;
    _lastTick = elapsed;
    _advance(passed > _longestFrame ? _longestFrame : passed);
  }

  void _advance(Duration passed) {
    _motion.advance(passed);
    _syncClock();
  }

  /// Painting alone moves no button for screen readers.
  void _markPlacesChanged() =>
      _covers.currentContext?.findRenderObject()?.markNeedsSemanticsUpdate();

  void _onSettled() {
    _markPlacesChanged();
    if (_hasNewSongs) setState(() {});
  }

  bool get _hasNewSongs =>
      !identical(widget.songs, _arranged) || widget.currentSongId != _arrangedCurrent;

  /// Only the look of the dragged cover needs a new build; its place does not.
  void _syncDragged() {
    if (_motion.dragged != _dragged) setState(() {});
  }

  bool _onDown(Offset place) {
    final isOnButton = _motion.grab(place, current: _currentIndex);
    _syncClock();
    return isOnButton;
  }

  bool _onMove(Offset place) {
    _motion.dragTo(place);
    _syncDragged();
    return _motion.dragged != null;
  }

  void _onUp() {
    final tapped = _motion.release();
    _syncDragged();
    if (tapped != null) _tap(tapped);
  }

  void _onCancel() {
    _motion.release(cancelled: true);
    _syncDragged();
  }

  /// Brings spots and covers up to date with the widget and its size.
  void _prepare(BuildContext context, Size size) {
    final key = (
      size: size,
      seed: widget.seed,
      signHeight: widget.signHeight,
      textScaler: MediaQuery.textScalerOf(context),
      bubbles: widget.bubbles,
    );
    if (key != _key) {
      _layOut(context, key);
    } else if (_hasNewSongs && !_motion.isBusy) {
      // During a drag this waits for [_onSettled], so that nothing jumps.
      // Songs that join move nothing. Without "and N more" they wait until the view opens again.
      final hidden = widget.songs.length - _spots.songs.length;
      if (_spots.more == null ? hidden >= 0 : hidden > 0) {
        _hidden = hidden;
        _arrange(keep: true);
      } else {
        _layOut(context, key);
      }
    }
    final now = {for (final song in widget.songs) song.id: song};
    _shown = [for (final song in _shown) now[song.id] ?? song];
    _dragged = _motion.dragged;
  }

  Size _boxOf(_LayoutKey key) => Size(
    (key.size.width - 2 * _sideRoom).clamp(1, double.infinity),
    (key.size.height - key.signHeight - _bottomRoom).clamp(1, double.infinity),
  );

  ({HoodSpots spots, int hidden}) _fit(BuildContext context, _LayoutKey key) => fitSpots(
    songCount: widget.songs.length,
    box: _boxOf(key),
    seed: key.seed,
    moreLabel: (hidden) => _labelSize(context, hidden),
    tuning: _spotTuning,
  );

  /// The usual layout keeps the gap of the bubbles, or the first touch would push every cover.
  SpotTuning get _spotTuning {
    final gap = widget.bubbles.gap;
    return SpotTuning(leastGap: gap, wantedGap: math.max(const SpotTuning().wantedGap, gap));
  }

  Size _labelSize(BuildContext context, int hidden) =>
      MoreButton.labelSize(context, AppLocalizations.of(context).mapMoreSongs(hidden));

  /// The usual layout, from the start.
  void _layOut(BuildContext context, _LayoutKey key) {
    final isFirst = _key == null;
    if (!isFirst) _motion.dispose();
    _key = key;
    final fit = _fit(context, key);
    _spots = fit.spots;
    _hidden = fit.hidden;
    final box = _boxOf(key);
    final centre = Offset(key.size.width / 2, key.signHeight + box.height / 2);
    _motion = InsideMotion(
      spots: _spots,
      centre: centre,
      moreLabel: _hidden == 0 ? Size.zero : _labelSize(context, _hidden),
      seed: key.seed,
      reduceMotion: AppMotion.isReduced(context),
      enters: isFirst,
      tuning: key.bubbles,
      onSettled: _onSettled,
    );
    _ground = Rect.fromCenter(
      center: centre - Offset(0, key.signHeight / 2 - _groundLift),
      width: 2 * (_spots.oval.halfWidth + _groundPastSides),
      height: 2 * (_spots.oval.halfHeight + key.signHeight / 2 + _groundPastEnds),
    );
    _trees = groundTrees(
      ground: _ground,
      spots: [
        for (final spot in _spots.songs) (centre: centre + spot.centre, diameter: spot.diameter),
        if (_spots.more case final more?) (centre: centre + more.centre, diameter: more.diameter),
      ],
      sign: _signRow.center,
      seed: key.seed,
    );
    _arrange(keep: false);
  }

  /// The sign's place, across the whole width.
  Rect get _signRow => Rect.fromLTWH(
    0,
    _motion.centre.dy - _spots.oval.halfHeight - widget.signHeight + _signDrop,
    _key!.size.width,
    widget.signHeight,
  );

  void _arrange({required bool keep}) {
    final played = [for (final s in widget.songs) (id: s.id, plays: s.plays)];
    final current = widget.currentSongId;
    final ids = keep
        ? keepSpots([for (final s in _shown) s.id], played, playing: current, tuning: _spotTuning)
        : arrangeSongs(played, playing: current, count: _spots.songs.length, tuning: _spotTuning);
    final byId = {for (final song in widget.songs) song.id: song};
    _shown = [for (final id in ids) byId[id]!];
    _arranged = widget.songs;
    _arrangedCurrent = current;
  }

  void _tap(int index) =>
      index < _shown.length ? widget.onSongTap?.call(_shown[index]) : widget.onMoreTap?.call();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      _prepare(context, constraints.biggest);
      final view = Stack(
        clipBehavior: Clip.none,
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(
              painter: GroundPainter(
                patch: _ground,
                trees: _trees,
                seed: widget.seed,
                colors: widget.colors,
              ),
            ),
          ),
          if (widget.sign != null)
            Positioned.fromRect(
              rect: _signRow,
              child: Center(child: widget.sign),
            ),
          RawGestureDetector(
            behavior: HitTestBehavior.translucent,
            excludeFromSemantics: true,
            gestures: {
              CoversTouchRecognizer: GestureRecognizerFactoryWithHandlers<CoversTouchRecognizer>(
                () => CoversTouchRecognizer(debugOwner: this),
                (touch) => touch
                  ..onDown = _onDown
                  ..onMove = _onMove
                  ..onUp = _onUp
                  ..onCancel = _onCancel,
              ),
            },
            child: Flow(
              key: _covers,
              delegate: _CoversDelegate(_motion, currentIndex: _currentIndex),
              clipBehavior: Clip.none,
              children: _buttons(context),
            ),
          ),
        ],
      );
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: widget.onGroundTap,
        child: view,
      );
    },
  );

  int? get _currentIndex {
    final index = _shown.indexWhere((song) => song.id == widget.currentSongId);
    return index < 0 ? null : index;
  }

  /// The loaded song also says "Now playing", as in the lists of songs.
  String _spokenName(AppLocalizations l10n, InsideSong song) {
    final name = widget.onSongTap == null
        ? '${song.title}, ${song.artist}'
        : l10n.mapPlaySong(song.title, song.artist);
    return song.id == widget.currentSongId ? '$name\n${l10n.songNowPlaying}' : name;
  }

  List<Widget> _buttons(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return [
      for (final (i, song) in _shown.indexed)
        RoundButton(
          key: ValueKey(song.id),
          order: i,
          label: _spokenName(l10n, song),
          onTap: widget.onSongTap == null ? null : () => _tap(i),
          child: RingedCover(
            song: song,
            diameter: _motion.diameterOf(i),
            colors: widget.colors,
            motion: _motion,
            isCurrent: song.id == widget.currentSongId,
            isPlaying: widget.isPlaying && !AppMotion.isReduced(context),
            isDragged: i == _dragged,
          ),
        ),
      if (_spots.more != null)
        RoundButton(
          key: const ValueKey('more'),
          order: _shown.length,
          label: widget.onMoreTap == null
              ? l10n.mapMoreSongs(_hidden)
              : l10n.mapMoreSongsLabel(_hidden),
          onTap: widget.onMoreTap,
          child: MoreButton(
            words: l10n.mapMoreSongs(_hidden),
            colors: widget.colors,
            diameter: _motion.diameterOf(_shown.length),
            isDragged: _shown.length == _dragged,
          ),
        ),
    ];
  }
}

/// Paints every button where [motion] says, without building or laying out anything.
class _CoversDelegate extends FlowDelegate {
  _CoversDelegate(this.motion, {required this.currentIndex}) : super(repaint: motion);

  final InsideMotion motion;

  final int? currentIndex;

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) =>
      BoxConstraints.tight(Size.square(motion.diameterOf(i)));

  @override
  void paintChildren(FlowPaintingContext context) {
    for (final i in motion.stack(current: currentIndex)) {
      context.paintChild(i, transform: motion.transformOf(i), opacity: motion.opacityOf(i));
    }
  }

  @override
  bool shouldRelayout(_CoversDelegate old) => old.motion != motion;

  @override
  bool shouldRepaint(_CoversDelegate old) =>
      old.motion != motion || old.currentIndex != currentIndex;
}
