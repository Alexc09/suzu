import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../theme/app_dimensions.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';

/// Whether lists get the app's own scrollbar. On a computer Flutter adds one by itself.
bool hasOwnScrollbar(TargetPlatform platform) => switch (platform) {
  TargetPlatform.android || TargetPlatform.iOS || TargetPlatform.fuchsia => true,
  TargetPlatform.macOS || TargetPlatform.windows || TargetPlatform.linux => false,
};

/// Puts a scrollbar at the side of the scroll view in [child]: it shows while the list scrolls and
/// fades after. Its thumb can be dragged to go through the whole list.
///
/// [child] holds one vertical scroll view; those inside that one are ignored. A list that can have
/// hundreds of rows should be a `LongSliverList`, or a drag builds every row it passes.
class ListScrollbar extends StatefulWidget {
  const ListScrollbar({super.key, this.padding = EdgeInsets.zero, required this.child});

  /// What floats over the list at its top and bottom: the bar runs between them.
  final EdgeInsets padding;
  final Widget child;

  /// So much at the side, where the thumb is seen, always takes hold of it. Further in, a
  /// [RowDragHandle] goes first.
  static const double _edgeWidth = 16;

  /// Whether the list around [context] is being dragged past faster than anybody can look at it, so
  /// a row leaves its picture for later. Rebuilds [context] when that changes.
  static bool isRushing(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_RushScope>()?.notifier?.value ?? false;

  @override
  State<ListScrollbar> createState() => _ListScrollbarState();
}

class _ListScrollbarState extends State<ListScrollbar> with SingleTickerProviderStateMixin {
  static const Duration _staysFor = Duration(milliseconds: 1500);

  /// A finger that rests this long on a place wants to see it.
  static const Duration _rushEndsAfter = Duration(milliseconds: 120);

  /// One step of the finger that moves the list by more than this share of a screen is a rush.
  static const double _rushStep = 0.25;

  late final AnimationController _opacity;
  final _Thumb _thumb = _Thumb();
  final ValueNotifier<bool> _isRushing = ValueNotifier(false);
  final GlobalKey _strip = GlobalKey();
  ScrollableState? _list;
  Timer? _hide;
  Timer? _rushEnd;

  /// From the top of the thumb to the finger.
  double _grab = 0;

  @override
  void initState() {
    super.initState();
    _opacity = AnimationController(vsync: this, duration: AppMotion.reducedMotionFade);
    _thumb.padding = widget.padding;
  }

  @override
  void didUpdateWidget(ListScrollbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _thumb.padding = widget.padding;
  }

  @override
  void dispose() {
    _hide?.cancel();
    _rushEnd?.cancel();
    _opacity.dispose();
    _thumb.dispose();
    _isRushing.dispose();
    super.dispose();
  }

  bool _isOurs(int depth, ScrollMetrics metrics) =>
      depth == 0 && metrics.axisDirection == AxisDirection.down;

  bool _onScroll(ScrollNotification notification) {
    if (!_isOurs(notification.depth, notification.metrics)) return false;
    if (notification is! ScrollUpdateNotification) return false;
    _follow(notification.context, notification.metrics);
    _show();
    return false;
  }

  /// The list got longer or shorter, or its guess of its length changed.
  bool _onMetrics(ScrollMetricsNotification notification) {
    if (!_isOurs(notification.depth, notification.metrics)) return false;
    _follow(notification.context, notification.metrics);
    // The end was further away than it seemed: a thumb held at the end stays with it.
    if (_thumb.isHeld && _thumb.share == 1) _goTo(1);
    return false;
  }

  void _follow(BuildContext? context, ScrollMetrics metrics) {
    if (context != null) _list = Scrollable.maybeOf(context);
    _thumb.follow(metrics);
  }

  void _show() {
    AppMotion.isReduced(context) ? _opacity.value = 1 : _opacity.forward();
    _hideLater();
  }

  void _hideLater() {
    _hide?.cancel();
    if (_thumb.isHeld) return;
    _hide = Timer(_staysFor, () {
      AppMotion.isReduced(context) ? _opacity.value = 0 : _opacity.reverse();
    });
  }

  bool _isOnThumb(Offset globalPosition) {
    final strip = _strip.currentContext?.findRenderObject();
    if (strip is! RenderBox || _opacity.value == 0 || _opacity.status == AnimationStatus.reverse) {
      return false;
    }
    final thumb = _thumb.placeIn(strip.size.height);
    if (thumb == null) return false;
    final y = strip.globalToLocal(globalPosition).dy;
    if (y < thumb.top || y > thumb.top + thumb.length) return false;
    return _isAtEdge(globalPosition) || !_isOnHandle(globalPosition);
  }

  bool _isAtEdge(Offset globalPosition) {
    final strip = _strip.currentContext!.findRenderObject()! as RenderBox;
    return strip.globalToLocal(globalPosition).dx >= strip.size.width - ListScrollbar._edgeWidth;
  }

  bool _isOnHandle(Offset globalPosition) {
    final box = context.findRenderObject()! as RenderBox;
    final touched = BoxHitTestResult();
    box.hitTest(touched, position: box.globalToLocal(globalPosition));
    return touched.path.any((entry) => entry.target is _RenderRowDragHandle);
  }

  void _onDragStart(DragStartDetails details) {
    final thumb = _thumb.placeIn(_strip.currentContext!.size!.height);
    if (thumb == null) return;
    _grab = details.localPosition.dy - thumb.top;
    _thumb.isHeld = true;
    _hide?.cancel();
  }

  void _onDragUpdate(DragUpdateDetails details) {
    final thumb = _thumb.placeIn(_strip.currentContext!.size!.height);
    if (!_thumb.isHeld || thumb == null) return;
    _goTo(((details.localPosition.dy - _grab - thumb.start) / thumb.way).clamp(0.0, 1.0));
  }

  void _onDragEnd() {
    if (!_thumb.isHeld) return;
    _thumb.isHeld = false;
    _endRush();
    _hideLater();
  }

  void _goTo(double share) {
    final list = _list;
    if (list == null || !list.mounted || !list.position.hasContentDimensions) return;
    final position = list.position;
    _thumb.share = share;
    final target =
        position.minScrollExtent + share * (position.maxScrollExtent - position.minScrollExtent);
    final step = (target - position.pixels).abs();
    if (step == 0) return;
    if (step > position.viewportDimension * _rushStep) {
      _isRushing.value = true;
      _rushEnd?.cancel();
      _rushEnd = Timer(_rushEndsAfter, _endRush);
    }
    position.jumpTo(target);
  }

  void _endRush() {
    _rushEnd?.cancel();
    _isRushing.value = false;
  }

  @override
  Widget build(BuildContext context) {
    if (!hasOwnScrollbar(defaultTargetPlatform)) return widget.child;
    final colors = context.colors;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: NotificationListener<ScrollMetricsNotification>(
            onNotification: _onMetrics,
            child: _RushScope(notifier: _isRushing, child: widget.child),
          ),
        ),
        Positioned(
          top: 0,
          bottom: 0,
          right: 0,
          width: AppSizes.minTouchTarget,
          child: RawGestureDetector(
            key: _strip,
            // The rows under it get every touch that is not on the thumb.
            behavior: HitTestBehavior.translucent,
            excludeFromSemantics: true,
            gestures: {
              _ThumbDragRecognizer: GestureRecognizerFactoryWithHandlers<_ThumbDragRecognizer>(
                () => _ThumbDragRecognizer(
                  isOnThumb: _isOnThumb,
                  // The handle would take the touch before the thumb's short rest is over.
                  isTakenAtOnce: _isOnHandle,
                ),
                (recognizer) => recognizer
                  ..onStart = _onDragStart
                  ..onUpdate = _onDragUpdate
                  ..onEnd = ((_) => _onDragEnd())
                  ..onCancel = _onDragEnd,
              ),
            },
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _ThumbPainter(
                  thumb: _thumb,
                  opacity: _opacity,
                  color: colors.onSurfaceVariant,
                  heldColor: colors.primary,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The drag handle at the side of a movable row. The thumb of a [ListScrollbar] leaves the touches on
/// it alone, but for those at the very edge of the list.
class RowDragHandle extends SingleChildRenderObjectWidget {
  const RowDragHandle({super.key, required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderRowDragHandle();
}

class _RenderRowDragHandle extends RenderProxyBox {}

class _RushScope extends InheritedNotifier<ValueNotifier<bool>> {
  const _RushScope({required super.notifier, required super.child});
}

/// Where the thumb is.
class _Thumb extends ChangeNotifier {
  static const double _gap = AppSpacing.xs;

  /// Long enough for a finger in the longest list. In a short list it does not grow with what is on
  /// the screen: a finger that only wants to scroll at the side would take hold of it by accident.
  static const double _leastLength = AppSizes.minTouchTarget;
  static const double _mostLength = 2 * AppSizes.minTouchTarget;

  EdgeInsets _padding = EdgeInsets.zero;
  double _share = 0;
  double _shownPart = 1;
  bool _isHeld = false;

  set padding(EdgeInsets value) {
    if (value == _padding) return;
    _padding = value;
    notifyListeners();
  }

  /// How far down the list is, from 0 to 1.
  double get share => _share;
  set share(double value) {
    if (value == _share) return;
    _share = value;
    notifyListeners();
  }

  bool get isHeld => _isHeld;
  set isHeld(bool value) {
    if (value == _isHeld) return;
    _isHeld = value;
    notifyListeners();
  }

  void follow(ScrollMetrics metrics) {
    final length = metrics.maxScrollExtent - metrics.minScrollExtent;
    final shownPart = length <= 0
        ? 1.0
        : metrics.viewportDimension / (metrics.viewportDimension + length);
    // While it is held the thumb is where the finger is.
    final share = _isHeld || length <= 0
        ? _share
        : ((metrics.pixels - metrics.minScrollExtent) / length).clamp(0.0, 1.0);
    if (shownPart == _shownPart && share == _share) return;
    _shownPart = shownPart;
    _share = share;
    notifyListeners();
  }

  /// In a strip of [height]: the thumb, where its way starts and how long that is. Null when there
  /// is nothing to scroll or no room for a thumb.
  ({double top, double length, double start, double way})? placeIn(double height) {
    if (_shownPart >= 1) return null;
    final start = _padding.top + _gap;
    final track = height - start - _padding.bottom - _gap;
    if (track < 2 * _leastLength) return null;
    final double length = (track * _shownPart).clamp(
      _leastLength,
      math.min(_mostLength, track / 2),
    );
    final way = track - length;
    return (top: start + _share * way, length: length, start: start, way: way);
  }
}

class _ThumbPainter extends CustomPainter {
  _ThumbPainter({
    required this.thumb,
    required this.opacity,
    required this.color,
    required this.heldColor,
  }) : super(repaint: Listenable.merge([thumb, opacity]));

  static const double _width = 4;
  static const double _heldWidth = 8;
  static const double _side = 3;

  final _Thumb thumb;
  final Animation<double> opacity;
  final Color color;
  final Color heldColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (opacity.value == 0) return;
    final place = thumb.placeIn(size.height);
    if (place == null) return;
    final width = thumb.isHeld ? _heldWidth : _width;
    final shown = thumb.isHeld ? heldColor : color;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width - _side - width, place.top, width, place.length),
        Radius.circular(width / 2),
      ),
      Paint()..color = shown.withValues(alpha: shown.a * opacity.value),
    );
  }

  /// Touches are for the thumb's own recognizer and the rows below.
  @override
  bool hitTest(Offset position) => false;

  @override
  bool shouldRepaint(_ThumbPainter oldDelegate) =>
      color != oldDelegate.color || heldColor != oldDelegate.heldColor;
}

/// Takes hold of the thumb after a short rest or a small move, before the list, the row under it or
/// a page that swipes can. A quick tap goes to the row, whose ⋮ button may lie there.
class _ThumbDragRecognizer extends VerticalDragGestureRecognizer {
  _ThumbDragRecognizer({required this.isOnThumb, required this.isTakenAtOnce}) {
    gestureSettings = const DeviceGestureSettings(touchSlop: _slop);
    dragStartBehavior = DragStartBehavior.down;
  }

  static const double _slop = 4;
  static const Duration _rest = Duration(milliseconds: 150);

  final bool Function(Offset globalPosition) isOnThumb;
  final bool Function(Offset globalPosition) isTakenAtOnce;
  Timer? _hold;

  @override
  bool isPointerAllowed(PointerEvent event) =>
      event is PointerDownEvent && isOnThumb(event.position) && super.isPointerAllowed(event);

  @override
  bool isPointerPanZoomAllowed(PointerPanZoomStartEvent event) => false;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    if (isTakenAtOnce(event.position)) return resolve(GestureDisposition.accepted);
    _hold ??= Timer(_rest, () => resolve(GestureDisposition.accepted));
  }

  void _stopHold() {
    _hold?.cancel();
    _hold = null;
  }

  @override
  void rejectGesture(int pointer) {
    _stopHold();
    super.rejectGesture(pointer);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    _stopHold();
    super.didStopTrackingLastPointer(pointer);
  }

  @override
  void dispose() {
    _stopHold();
    super.dispose();
  }
}
