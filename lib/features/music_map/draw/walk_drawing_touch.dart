import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/music_map/map_kind.dart';
import '../../../data/providers.dart';
import '../layout/walk_line.dart';
import '../town/town_scene.dart';
import 'walk_drawing.dart';

/// A touch that begins this close to a side of the town may be Android's Back: it draws nothing.
const _backGestureEdge = 14.0;

/// A finger this near the top or the bottom of the town's visible part scrolls the page on.
const _scrollZone = 48.0;

/// In a low window the two zones leave half of the visible part free.
const _zoneShare = 0.25;

/// Pixels a second at the edge and beyond it; slower further in.
const _scrollSpeed = 480.0;

/// Lies over the town while a walk is drawn and takes every touch from it and from the page's
/// scrolling. One finger draws. A town taller than the page scrolls by itself while the finger is near
/// the edge of what shows of it, and the line goes on. Two fingers scroll the page and draw nothing;
/// a finger that joins a line of two stops or more does nothing.
class WalkDrawingTouch extends ConsumerStatefulWidget {
  const WalkDrawingTouch({
    super.key,
    required this.drawing,
    required this.scene,
    required this.onStart,
    required this.onStop,
    required this.onDrawn,
  });

  final WalkDrawing drawing;

  /// Another scene throws the line away: its stops were somewhere else.
  final TownScene scene;

  /// A finger begins a line.
  final VoidCallback onStart;

  /// The line has reached a new stop, or lost them all.
  final VoidCallback onStop;

  /// The finger is lifted, after these stops. Not called for a touch that the system took away.
  final ValueChanged<List<MapKind>> onDrawn;

  @override
  ConsumerState<WalkDrawingTouch> createState() => _WalkDrawingTouchState();
}

class _WalkDrawingTouchState extends ConsumerState<WalkDrawingTouch>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;

  /// The finger that draws, and where it is on the screen.
  int? _pointer;
  Offset _finger = Offset.zero;

  /// The fingers on the town, and whether they scroll it, until the last one is lifted.
  final Set<int> _fingers = {};
  bool _isScrolling = false;

  RenderBox get _town => context.findRenderObject()! as RenderBox;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_scrollOn);
  }

  @override
  void didUpdateWidget(WalkDrawingTouch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.scene, widget.scene)) _letGo();
  }

  @override
  void dispose() {
    // The finger may still be down.
    _letGo();
    _ticker.dispose();
    super.dispose();
  }

  void _down(PointerDownEvent event) {
    final x = event.localPosition.dx;
    if (x < _backGestureEdge || x > _town.size.width - _backGestureEdge) return;
    _fingers.add(event.pointer);
    if (_fingers.length > 1) return _join();
    _pointer = event.pointer;
    widget.drawing.start(
      widget.scene,
      WalkLine(widget.scene.layout, ref.read(tuningProvider).musicMap),
    );
    widget.onStart();
    _moveTo(event.position);
  }

  /// One more finger: they scroll, unless the line is a walk already.
  void _join() {
    if (_isScrolling || widget.drawing.stopsIn(widget.scene).length > 1) return;
    _isScrolling = true;
    _letGo();
    widget.onStop();
  }

  void _move(PointerMoveEvent event) {
    if (_isScrolling && _fingers.contains(event.pointer)) {
      _scrollBy(-event.delta.dy / _fingers.length);
    } else if (event.pointer == _pointer) {
      _moveTo(event.position);
    }
  }

  void _moveTo(Offset finger) {
    _finger = finger;
    _addPoint();
    if (_scrollStep() == 0) {
      _ticker.stop();
    } else if (!_ticker.isActive) {
      _lastTick = Duration.zero;
      _ticker.start();
    }
  }

  // Not the event's own localPosition: that one doesn't know that the page has scrolled since the
  // finger came down.
  void _addPoint() {
    if (widget.drawing.moveTo(_town.globalToLocal(_finger))) widget.onStop();
  }

  void _up(PointerUpEvent event) {
    _lift(event);
    if (event.pointer != _pointer) return;
    _moveTo(event.position);
    final stops = widget.drawing.stopsIn(widget.scene);
    _letGo();
    widget.onDrawn(stops);
  }

  void _cancel(PointerCancelEvent event) {
    _lift(event);
    if (event.pointer != _pointer) return;
    _letGo();
    widget.onStop();
  }

  void _lift(PointerEvent event) {
    _fingers.remove(event.pointer);
    if (_fingers.isEmpty) _isScrolling = false;
  }

  void _letGo() {
    _pointer = null;
    _ticker.stop();
    widget.drawing.drop();
  }

  void _scrollOn(Duration time) {
    final passed = time - _lastTick;
    _lastTick = time;
    final step = _scrollStep();
    if (step == 0) return _ticker.stop();
    _scrollBy(step * passed.inMicroseconds / Duration.microsecondsPerSecond);
    _addPoint();
  }

  /// Down when positive, as far as the page goes.
  void _scrollBy(double way) {
    final scroll = Scrollable.maybeOf(context)?.position;
    if (scroll == null) return;
    scroll.jumpTo((scroll.pixels + way).clamp(scroll.minScrollExtent, scroll.maxScrollExtent));
  }

  /// How fast the page scrolls under the finger, in pixels a second: down when positive. 0 when the
  /// finger is not at an edge, or the page is at its end.
  double _scrollStep() {
    final scrollable = Scrollable.maybeOf(context);
    if (scrollable == null) return 0;
    final scroll = scrollable.position;
    final page = scrollable.context.findRenderObject()! as RenderBox;
    final finger = page.globalToLocal(_finger).dy;
    // Scrolled to the end, the town stands right over the bar: what is under it then is covered.
    final townEnd = _town.localToGlobal(Offset(0, _town.size.height), ancestor: page).dy;
    final bottom = townEnd + scroll.pixels - scroll.maxScrollExtent;
    final zone = math.min(_scrollZone, math.max(1, bottom * _zoneShare));
    final up = (zone - finger) / zone;
    final down = (finger - (bottom - zone)) / zone;
    if (up > 0 && scroll.extentBefore > 0) return -math.min(1, up) * _scrollSpeed;
    if (down > 0 && scroll.extentAfter > 0) return math.min(1, down) * _scrollSpeed;
    return 0;
  }

  @override
  Widget build(BuildContext context) => RawGestureDetector(
    behavior: HitTestBehavior.opaque,
    excludeFromSemantics: true,
    // Wins the touch at once, before the page's scrolling or a tap can.
    gestures: {
      EagerGestureRecognizer: GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
        EagerGestureRecognizer.new,
        (_) {},
      ),
    },
    child: Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _down,
      onPointerMove: _move,
      onPointerUp: _up,
      onPointerCancel: _cancel,
      child: const SizedBox.expand(),
    ),
  );
}
