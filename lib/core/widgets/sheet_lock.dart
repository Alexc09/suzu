import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// Keeps a sheet open while [isLocked]: Back, a tap beside it and a drag down do nothing. Flutter's
/// own [PopScope] does not stop the drag, which closes the sheet without asking it.
class SheetLock extends StatelessWidget {
  const SheetLock({super.key, required this.isLocked, required this.child});

  final bool isLocked;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    context.findAncestorStateOfType<_SheetLockAreaState>()?._isLocked = isLocked;
    return PopScope(canPop: !isLocked, child: child);
  }
}

/// Around a whole sheet: while a [SheetLock] inside is locked, takes the drags that would close it.
class SheetLockArea extends StatefulWidget {
  const SheetLockArea({super.key, required this.child});

  final Widget child;

  @override
  State<SheetLockArea> createState() => _SheetLockAreaState();
}

class _SheetLockAreaState extends State<SheetLockArea> {
  // Read when a finger lands; nothing on screen depends on it, so it needs no rebuild.
  bool _isLocked = false;

  @override
  Widget build(BuildContext context) => RawGestureDetector(
    behavior: HitTestBehavior.translucent,
    excludeFromSemantics: true,
    gestures: {
      _LockedDragRecognizer: GestureRecognizerFactoryWithHandlers<_LockedDragRecognizer>(
        () => _LockedDragRecognizer(() => _isLocked),
        (recognizer) => recognizer.onUpdate = (_) {},
      ),
    },
    child: widget.child,
  );
}

class _LockedDragRecognizer extends VerticalDragGestureRecognizer {
  _LockedDragRecognizer(this._isLocked);

  final bool Function() _isLocked;

  @override
  bool isPointerAllowed(PointerEvent event) => _isLocked() && super.isPointerAllowed(event);
}
