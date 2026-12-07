import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Buttons side by side, each with an equal share of the width. When one of them needs more than
/// its share (large text, a long translation), they stand below each other, so no word is cut.
class EvenButtonRow extends MultiChildRenderObjectWidget {
  const EvenButtonRow({super.key, required this.gap, required super.children});

  final double gap;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderEvenButtonRow(gap: gap, textDirection: Directionality.of(context));

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderEvenButtonRow)
      ..gap = gap
      ..textDirection = Directionality.of(context);
  }
}

class _EvenButtonParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderEvenButtonRow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _EvenButtonParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _EvenButtonParentData> {
  _RenderEvenButtonRow({required this._gap, required this._textDirection});

  double _gap;
  set gap(double value) {
    if (value == _gap) return;
    _gap = value;
    markNeedsLayout();
  }

  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _EvenButtonParentData) child.parentData = _EvenButtonParentData();
  }

  double get _gaps => _gap * math.max(0, childCount - 1);

  double _widest(double Function(RenderBox child) widthOf) =>
      getChildrenAsList().fold(0, (widest, child) => math.max(widest, widthOf(child)));

  /// Each button's width, and whether they stand below each other.
  ({double width, bool isStacked}) _place(double maxWidth) {
    if (childCount == 0) return (width: maxWidth, isStacked: false);
    final share = (maxWidth - _gaps) / childCount;
    final isStacked =
        childCount > 1 && _widest((child) => child.getMaxIntrinsicWidth(double.infinity)) > share;
    return (width: isStacked ? maxWidth : share, isStacked: isStacked);
  }

  double _heightOf(double maxWidth, double Function(RenderBox child, double width) childHeight) {
    final (:width, :isStacked) = _place(maxWidth);
    final heights = [for (final child in getChildrenAsList()) childHeight(child, width)];
    if (heights.isEmpty) return 0;
    return isStacked
        ? heights.reduce((sum, height) => sum + height) + _gaps
        : heights.reduce(math.max);
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      _widest((child) => child.getMinIntrinsicWidth(height));

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _widest((child) => child.getMaxIntrinsicWidth(height)) * childCount + _gaps;

  @override
  double computeMinIntrinsicHeight(double width) =>
      _heightOf(width, (child, childWidth) => child.getMinIntrinsicHeight(childWidth));

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _heightOf(width, (child, childWidth) => child.getMaxIntrinsicHeight(childWidth));

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.constrain(
    Size(
      constraints.maxWidth,
      _heightOf(
        constraints.maxWidth,
        (child, width) => child.getDryLayout(BoxConstraints.tightFor(width: width)).height,
      ),
    ),
  );

  @override
  void performLayout() {
    final (:width, :isStacked) = _place(constraints.maxWidth);
    final children = getChildrenAsList();
    for (final child in children) {
      child.layout(BoxConstraints.tightFor(width: width), parentUsesSize: true);
    }
    final rowHeight = _heightOf(constraints.maxWidth, (child, _) => child.size.height);
    var along = 0.0;
    for (final child in children) {
      final start = _textDirection == TextDirection.ltr
          ? along
          : constraints.maxWidth - along - width;
      (child.parentData! as _EvenButtonParentData).offset = isStacked
          ? Offset(0, along)
          : Offset(start, (rowHeight - child.size.height) / 2);
      along += (isStacked ? child.size.height : width) + _gap;
    }
    size = constraints.constrain(Size(constraints.maxWidth, rowHeight));
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) => defaultPaint(context, offset);
}
