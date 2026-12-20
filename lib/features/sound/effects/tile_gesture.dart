import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// The sheet around a tile is taller than the screen: up and down on the tile scrolls it.
bool canSheetScroll(BuildContext tile) {
  final position = tile.findAncestorStateOfType<ScrollableState>()?.position;
  return position != null && position.maxScrollExtent > position.minScrollExtent;
}

/// One finger on an effect's tile. After [slop] the direction is clear: sideways is a drag on the
/// tile, up or down scrolls the sheet. When there is nothing to scroll, up and down do nothing, so
/// a drag on a tile never moves or closes the sheet. A finger that stays within [slop] taps.
class TileGestureRecognizer extends OneSequenceGestureRecognizer {
  TileGestureRecognizer({super.debugOwner});

  static const double slop = 8;

  late void Function() onTap;
  late void Function() onDragStart;

  /// The finger's place on the tile.
  late void Function(Offset position) onDragUpdate;
  late void Function() onDragEnd;
  late bool Function() canScroll;

  /// The finger came down on the settings control: the tile leaves it alone, so a drag that starts
  /// there does nothing.
  bool Function(Offset globalPosition) isOnControl = _nowhere;

  static bool _nowhere(Offset _) => false;

  _Phase _phase = _Phase.idle;
  bool _hasWon = false;
  Offset _start = Offset.zero;

  @override
  bool isPointerAllowed(PointerDownEvent event) =>
      super.isPointerAllowed(event) && !isOnControl(event.position);

  @override
  void addAllowedPointer(PointerDownEvent event) {
    if (_phase != _Phase.idle) return;
    super.addAllowedPointer(event);
    _phase = _Phase.waiting;
    _hasWon = false;
    _start = event.localPosition;
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerMoveEvent) {
      if (_phase == _Phase.waiting) _decide(event);
      if (_phase == _Phase.dragging) onDragUpdate(event.localPosition);
    } else if (event is PointerUpEvent) {
      switch (_phase) {
        case _Phase.waiting when _hasWon:
          _phase = _Phase.idle;
          onTap();
        case _Phase.waiting:
          // Something on the tile (a room of Reverb) may win the tap.
          _phase = _Phase.released;
        case _Phase.dragging:
          _phase = _Phase.idle;
          onDragEnd();
        case _Phase.idle || _Phase.ignoring || _Phase.released:
          _phase = _Phase.idle;
      }
      stopTrackingPointer(event.pointer);
    } else if (event is PointerCancelEvent) {
      final wasDragging = _phase == _Phase.dragging;
      _phase = _Phase.idle;
      if (wasDragging) onDragEnd();
      resolve(GestureDisposition.rejected);
      stopTrackingPointer(event.pointer);
    }
  }

  void _decide(PointerMoveEvent event) {
    final moved = event.localPosition - _start;
    final sideways = moved.dx.abs();
    final upOrDown = moved.dy.abs();
    if (math.max(sideways, upOrDown) < slop) return;
    if (sideways > upOrDown) {
      _phase = _Phase.dragging;
      resolve(GestureDisposition.accepted);
      onDragStart();
    } else {
      _phase = _Phase.ignoring;
      resolve(canScroll() ? GestureDisposition.rejected : GestureDisposition.accepted);
    }
  }

  @override
  void acceptGesture(int pointer) {
    _hasWon = true;
    if (_phase != _Phase.released) return;
    _phase = _Phase.idle;
    onTap();
  }

  @override
  void rejectGesture(int pointer) {
    _phase = _Phase.idle;
    stopTrackingPointer(pointer);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {}

  @override
  String get debugDescription => 'effect tile';
}

enum _Phase { idle, waiting, dragging, ignoring, released }
