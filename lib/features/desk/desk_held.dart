import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Tells whether a finger lies on the picture of a part that is dragged, from the first touch on.
/// It goes inside the `DeskDragArea`, so that touches beside a small picture count too.
class DeskHeld extends StatefulWidget {
  const DeskHeld({super.key, required this.builder});

  /// Called once per change of the scene, not per touch: listen to [isHeld] as low as possible.
  final Widget Function(BuildContext context, ValueListenable<bool> isHeld) builder;

  @override
  State<DeskHeld> createState() => _DeskHeldState();
}

class _DeskHeldState extends State<DeskHeld> {
  final _isHeld = ValueNotifier(false);
  int? _finger;

  void _hold(PointerDownEvent finger) {
    _finger ??= finger.pointer;
    _isHeld.value = true;
  }

  void _release(PointerEvent finger) {
    // The finger still tells this part when it leaves after the scene went away.
    if (!mounted || _finger != finger.pointer) return;
    _finger = null;
    _isHeld.value = false;
  }

  @override
  void dispose() {
    _isHeld.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.opaque,
    onPointerDown: _hold,
    onPointerUp: _release,
    onPointerCancel: _release,
    child: widget.builder(context, _isHeld),
  );
}
