import 'package:flutter/gestures.dart';

/// The one finger on the covers of an open neighbourhood. All covers share this recognizer, so a
/// second finger never moves a second cover: it is ignored.
///
/// It takes a finger when [onDown] says that it is on a cover, and claims the touch from a
/// scrolling parent as soon as [onMove] says that it is a drag. Each finger taken ends with
/// exactly one [onUp] or [onCancel].
class CoversTouchRecognizer extends OneSequenceGestureRecognizer {
  CoversTouchRecognizer({super.debugOwner});

  late bool Function(Offset place) onDown;
  late bool Function(Offset place) onMove;
  late void Function() onUp;
  late void Function() onCancel;

  /// The finger on a cover.
  int? _pointer;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    if (_pointer != null || event.buttons != kPrimaryButton) return;
    if (!onDown(event.localPosition)) return;
    super.addAllowedPointer(event);
    _pointer = event.pointer;
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event.pointer != _pointer) return;
    if (event is PointerMoveEvent) {
      if (onMove(event.localPosition)) resolve(GestureDisposition.accepted);
    } else if (event is PointerUpEvent) {
      // A button beats whatever lies behind it. Whoever claimed the touch before has it already.
      resolve(GestureDisposition.accepted);
      _end(onUp);
    } else if (event is PointerCancelEvent) {
      _end(onCancel);
      resolve(GestureDisposition.rejected);
    }
    stopTrackingIfPointerNoLongerDown(event);
  }

  @override
  void rejectGesture(int pointer) {
    if (pointer != _pointer) return;
    _end(onCancel);
    stopTrackingPointer(pointer);
  }

  void _end(void Function() call) {
    _pointer = null;
    call();
  }

  @override
  void didStopTrackingLastPointer(int pointer) {}

  @override
  void dispose() {
    _pointer = null;
    super.dispose();
  }

  @override
  String get debugDescription => 'covers';
}
