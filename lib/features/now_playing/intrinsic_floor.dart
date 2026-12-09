import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Reports [minHeight] as its child's intrinsic height, so [IntrinsicHeight] can size a page
/// without asking a scrolling view (which can't answer).
class IntrinsicFloor extends SingleChildRenderObjectWidget {
  const IntrinsicFloor({super.key, required this.minHeight, super.child});

  final double minHeight;

  @override
  RenderObject createRenderObject(BuildContext context) => RenderIntrinsicFloor(minHeight);

  @override
  void updateRenderObject(BuildContext context, RenderIntrinsicFloor renderObject) =>
      renderObject.minHeight = minHeight;
}

class RenderIntrinsicFloor extends RenderProxyBox {
  RenderIntrinsicFloor(this._minHeight);

  double _minHeight;

  set minHeight(double value) {
    if (value == _minHeight) return;
    _minHeight = value;
    markNeedsLayout();
  }

  @override
  double computeMinIntrinsicHeight(double width) => _minHeight;

  @override
  double computeMaxIntrinsicHeight(double width) => _minHeight;

  @override
  double computeMinIntrinsicWidth(double height) => 0;

  @override
  double computeMaxIntrinsicWidth(double height) => 0;
}
