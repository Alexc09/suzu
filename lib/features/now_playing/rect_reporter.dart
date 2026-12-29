import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Tells [onRect] where its child is on screen (global coordinates) whenever that changes. It
/// checks after every frame the app draws (it never asks for a frame itself): a parent that moves
/// without repainting this child, as after a rotation, would leave a check made while painting
/// out of date.
class RectReporter extends SingleChildRenderObjectWidget {
  const RectReporter({super.key, required this.onRect, super.child});

  final ValueChanged<Rect> onRect;

  @override
  RenderObject createRenderObject(BuildContext context) => RenderRectReporter(onRect);

  @override
  void updateRenderObject(BuildContext context, RenderRectReporter renderObject) =>
      renderObject.onRect = onRect;
}

/// The render side of [RectReporter].
class RenderRectReporter extends RenderProxyBox {
  RenderRectReporter(this.onRect);

  ValueChanged<Rect> onRect;
  Rect? _reported;
  bool _isChecking = false;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    if (_isChecking) return;
    _isChecking = true;
    SchedulerBinding.instance.addPostFrameCallback(_check);
  }

  void _check(Duration _) {
    if (!attached) {
      _isChecking = false;
      return;
    }
    if (hasSize) {
      final rect = localToGlobal(Offset.zero) & size;
      if (rect != _reported) {
        _reported = rect;
        onRect(rect);
      }
    }
    SchedulerBinding.instance.addPostFrameCallback(_check);
  }
}
