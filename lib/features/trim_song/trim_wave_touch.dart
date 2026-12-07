import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart' show Size;

import 'trim_selection.dart';
import 'trim_view_model.dart';

/// What a finger on the waveform moves.
enum TrimDrag { start, end, kept, scroll }

extension on TrimDrag {
  TrimEdge? get edge => switch (this) {
    TrimDrag.start => TrimEdge.start,
    TrimDrag.end => TrimEdge.end,
    TrimDrag.kept || TrimDrag.scroll => null,
  };
}

/// One finger on the waveform, from where it went down.
class _Finger {
  _Finger({
    required this.drag,
    required this.x,
    required this.ms,
    required this.handleX,
    required this.state,
  }) : startX = x;

  /// Null: it moves nothing (outside the kept part with the whole song in view).
  final TrimDrag? drag;
  final double startX;
  double x;

  /// The moment it went down on, and the page then.
  final double ms;
  final TrimSongState state;

  /// Where the line of the handle it drags was.
  final double handleX;
  bool hasMoved = false;
}

typedef _Pinch = ({double distance, double ms, double spanMs});

/// The fingers on the waveform (design `bindWave`): one drags a handle, or the kept part while
/// the whole song shows, or scrolls; two pinch. A tap inside the kept part plays from there.
/// Places are in dp from the waveform's top left corner.
class TrimWaveTouch {
  TrimWaveTouch({required this.viewModel, required this.readState, required this.onDragChanged});

  final TrimSongViewModel viewModel;
  final TrimSongState Function() readState;

  /// A drag began to move (its kind) or ended (null).
  final void Function(TrimDrag?) onDragChanged;

  /// The waveform's size, kept up to date by the widget.
  Size size = Size.zero;

  /// How far a handle's touch area reaches from its line: 28 on the side of its tab, 16 inside
  /// the kept part, and 6 above and below the waveform.
  static const double handleOutside = 28;
  static const double handleInside = 16;
  static const double handleOverhang = 6;

  /// A finger that moved less than this is a tap.
  static const double _tapSlop = 6;

  /// Fingers closer than this count as this far apart, so the zoom never jumps.
  static const double _minPinchDistance = 24;

  /// A handle held in this outer share of the waveform scrolls it on, up to one width in
  /// [_fullScrollMs].
  static const double _edgeShare = 0.06;
  static const double _fullScrollMs = 1200;
  static const double _longestFrameMs = 50;

  final Map<int, Offset> _pointers = {};
  _Finger? _finger;
  _Pinch? _pinch;

  double _fraction(double x) => x / size.width;

  /// Whether a touch at [at] is on the waveform or a handle.
  bool takes(Offset at) => (Offset.zero & size).contains(at) || _handleAt(at) != null;

  TrimDrag? _handleAt(Offset at) {
    final selection = readState().selection;
    final viewport = readState().viewport;
    if (selection == null || viewport == null) return null;
    if (at.dy < -handleOverhang || at.dy > size.height + handleOverhang) return null;
    final startX = viewport.fractionOf(selection.startMs) * size.width;
    final endX = viewport.fractionOf(selection.endMs) * size.width;
    final isOnStart =
        viewport.contains(selection.startMs) &&
        at.dx >= startX - handleOutside &&
        at.dx <= startX + handleInside;
    final isOnEnd =
        viewport.contains(selection.endMs) &&
        at.dx >= endX - handleInside &&
        at.dx <= endX + handleOutside;
    // Close together, each handle has its own side.
    if (isOnStart && isOnEnd) return at.dx < (startX + endX) / 2 ? TrimDrag.start : TrimDrag.end;
    if (isOnStart) return TrimDrag.start;
    return isOnEnd ? TrimDrag.end : null;
  }

  void down(int pointer, Offset at) {
    if (_pointers.length > 1 || readState().isSaving) return;
    _pointers[pointer] = at;
    if (_pointers.length == 2) return _startPinch();
    final state = readState();
    final viewport = state.viewport!;
    final ms = viewport.msAt(_fraction(at.dx));
    final drag =
        _handleAt(at) ??
        (viewport.isZoomed
            ? TrimDrag.scroll
            : state.selection!.contains(ms)
            ? TrimDrag.kept
            : null);
    final edge = drag?.edge;
    _finger = _Finger(
      drag: drag,
      x: at.dx,
      ms: ms,
      handleX: edge == null ? 0 : viewport.fractionOf(state.selection!.msOf(edge)) * size.width,
      state: state,
    );
  }

  void _startPinch() {
    final finger = _finger;
    if (finger != null && finger.hasMoved && finger.drag != TrimDrag.scroll) {
      viewModel.restore(finger.state.selection!, finger.state.playheadMs);
    }
    _endDrag();
    final viewport = readState().viewport!;
    final (:middle, :distance) = _pair();
    _pinch = (distance: distance, ms: viewport.msAt(_fraction(middle)), spanMs: viewport.spanMs);
    viewModel.showByHand(viewport);
  }

  ({double middle, double distance}) _pair() {
    final [first, second] = _pointers.values.toList();
    return (
      middle: (first.dx + second.dx) / 2,
      distance: math.max(_minPinchDistance, (first - second).distance),
    );
  }

  void move(int pointer, Offset at) {
    if (!_pointers.containsKey(pointer)) return;
    _pointers[pointer] = at;
    final pinch = _pinch;
    if (pinch != null) {
      if (_pointers.length < 2) return;
      final (:middle, :distance) = _pair();
      viewModel.showByHand(
        readState().viewport!.holding(
          pinch.ms,
          fraction: _fraction(middle),
          spanMs: pinch.spanMs * pinch.distance / distance,
        ),
      );
      return;
    }
    final finger = _finger;
    final drag = finger?.drag;
    if (finger == null || drag == null) return;
    finger.x = at.dx;
    if (!finger.hasMoved) {
      if ((at.dx - finger.startX).abs() < _tapSlop) return;
      finger.hasMoved = true;
      onDragChanged(drag);
    }
    _pull(finger, drag);
  }

  void _pull(_Finger finger, TrimDrag drag) {
    final viewport = readState().viewport!;
    final movedMs = _fraction(finger.x - finger.startX) * viewport.spanMs;
    final start = finger.state;
    switch (drag) {
      case TrimDrag.start || TrimDrag.end:
        final edge = drag.edge!;
        // The finger keeps its distance to the handle's line, which stays in view.
        final lineX = finger.x - finger.startX + finger.handleX;
        viewModel.dragEdge(edge, viewport.msAt(_fraction(lineX).clamp(0, 1)));
      case TrimDrag.kept:
        viewModel.moveKept(start.selection!, movedMs);
      case TrimDrag.scroll:
        viewModel.showByHand(viewport.show(fromMs: start.viewport!.fromMs - movedMs));
    }
  }

  /// Called each frame while a handle is dragged: near a side, the waveform scrolls on.
  void holdAtEdge(Duration sinceLastFrame) {
    final finger = _finger;
    final drag = finger?.drag;
    final viewport = readState().viewport;
    if (finger == null || drag?.edge == null || viewport == null || !viewport.isZoomed) return;
    final at = _fraction(finger.x);
    // Only towards the side the finger moved to, so grabbing a handle there scrolls nothing.
    final beyond = at > 1 - _edgeShare && finger.x > finger.startX
        ? at - (1 - _edgeShare)
        : at < _edgeShare && finger.x < finger.startX
        ? at - _edgeShare
        : 0.0;
    if (beyond == 0) return;
    final frameMs = math.min(
      _longestFrameMs,
      sinceLastFrame.inMicroseconds / Duration.microsecondsPerMillisecond,
    );
    viewModel.show(
      viewport.scrolledBy((beyond / _edgeShare).clamp(-1, 1) * frameMs / _fullScrollMs),
    );
    _pull(finger, drag!);
  }

  void up(int pointer, {required bool isCancelled}) {
    if (_pointers.remove(pointer) == null) return;
    if (_pinch != null) {
      // The finger that is left does nothing until it lifts.
      if (_pointers.isEmpty) _pinch = null;
      return;
    }
    final finger = _finger;
    _endDrag();
    if (finger == null || finger.hasMoved || isCancelled) return;
    final isOnKept =
        (finger.drag == TrimDrag.kept || finger.drag == TrimDrag.scroll) &&
        finger.state.selection!.contains(finger.ms);
    if (isOnKept) viewModel.playFrom(finger.ms);
  }

  void _endDrag() {
    final hadMoved = _finger?.hasMoved ?? false;
    _finger = null;
    if (hadMoved) onDragChanged(null);
  }
}

/// Takes every finger that goes down where [takes] says so, at once: a drag on the waveform must
/// not scroll the page, whichever way it starts.
class TouchAreaRecognizer extends OneSequenceGestureRecognizer {
  TouchAreaRecognizer({super.debugOwner});

  bool Function(Offset at) takes = (_) => false;
  void Function(int pointer, Offset at) onDown = (_, _) {};
  void Function(int pointer, Offset at) onMove = (_, _) {};
  void Function(int pointer, {required bool isCancelled}) onUp = (_, {required isCancelled}) {};

  @override
  bool isPointerAllowed(PointerDownEvent event) =>
      event.buttons == kPrimaryButton &&
      takes(event.localPosition) &&
      super.isPointerAllowed(event);

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolvePointer(event.pointer, GestureDisposition.accepted);
    onDown(event.pointer, event.localPosition);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerMoveEvent) {
      onMove(event.pointer, event.localPosition);
    } else if (event is PointerUpEvent || event is PointerCancelEvent) {
      onUp(event.pointer, isCancelled: event is PointerCancelEvent);
      stopTrackingPointer(event.pointer);
    }
  }

  @override
  void didStopTrackingLastPointer(int pointer) {}

  @override
  String get debugDescription => 'touch area';
}
