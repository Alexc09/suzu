import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Lets [child] reach [bottom] dp past its own place: the fade under a top bar lies over the list
/// without taking room or taps there.
class Overhang extends SingleChildRenderObjectWidget {
  const Overhang({super.key, required this.bottom, required super.child});

  final double bottom;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderOverhang(bottom);

  @override
  void updateRenderObject(BuildContext context, covariant RenderObject renderObject) =>
      (renderObject as _RenderOverhang).bottom = bottom;
}

class _RenderOverhang extends RenderProxyBox {
  _RenderOverhang(this._bottom);

  double _bottom;
  set bottom(double value) {
    if (value == _bottom) return;
    _bottom = value;
    markNeedsLayout();
  }

  BoxConstraints _withRoom(BoxConstraints constraints) => constraints.copyWith(
    minHeight: constraints.minHeight + _bottom,
    maxHeight: constraints.maxHeight + _bottom,
  );

  @override
  double computeMinIntrinsicHeight(double width) =>
      super.computeMinIntrinsicHeight(width) - _bottom;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      super.computeMaxIntrinsicHeight(width) - _bottom;

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final childSize = child!.getDryLayout(_withRoom(constraints));
    return Size(childSize.width, childSize.height - _bottom);
  }

  @override
  void performLayout() {
    final child = this.child!..layout(_withRoom(constraints), parentUsesSize: true);
    size = Size(child.size.width, child.size.height - _bottom);
  }

  @override
  Rect get paintBounds => Offset.zero & Size(size.width, size.height + _bottom);
}
