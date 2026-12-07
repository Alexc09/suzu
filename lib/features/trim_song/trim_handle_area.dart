import 'package:flutter/material.dart';

/// A box in pixels of the screen.
typedef TrimScreenArea = ({int left, int top, int right, int bottom});

/// Tells Android where the waveform is, so a swipe that starts on a handle at the side of the
/// screen drags it instead of going Back (and losing the trim).
class TrimHandleArea extends StatefulWidget {
  const TrimHandleArea({super.key, required this.child, required this.onChanged});

  final Widget child;

  /// Called after the waveform moved, and with null when it goes away.
  final ValueChanged<TrimScreenArea?> onChanged;

  @override
  State<TrimHandleArea> createState() => _TrimHandleAreaState();
}

class _TrimHandleAreaState extends State<TrimHandleArea> {
  TrimScreenArea? _told;
  ScrollPosition? _position;
  Animation<double>? _routeMove;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _position?.isScrollingNotifier.removeListener(_tell);
    _position = Scrollable.maybeOf(context)?.position?..isScrollingNotifier.addListener(_tell);
    // Also runs after a rotation, which changes the pixels.
    MediaQuery.sizeOf(context);
    WidgetsBinding.instance.addPostFrameCallback((_) => _tell());
    _routeMove?.removeStatusListener(_onRouteMoved);
    _routeMove = ModalRoute.of(context)?.animation?..addStatusListener(_onRouteMoved);
  }

  void _onRouteMoved(AnimationStatus status) {
    if (status.isCompleted) _tell();
  }

  @override
  void dispose() {
    _position?.isScrollingNotifier.removeListener(_tell);
    _routeMove?.removeStatusListener(_onRouteMoved);
    widget.onChanged(null);
    super.dispose();
  }

  void _tell() {
    if (!mounted) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    final ratio = MediaQuery.devicePixelRatioOf(context);
    final rect = box.localToGlobal(Offset.zero) & box.size;
    final area = (
      left: (rect.left * ratio).floor(),
      top: (rect.top * ratio).floor(),
      right: (rect.right * ratio).ceil(),
      bottom: (rect.bottom * ratio).ceil(),
    );
    if (area == _told) return;
    _told = area;
    widget.onChanged(area);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
