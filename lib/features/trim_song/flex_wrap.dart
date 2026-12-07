import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Children side by side that share the width and wrap to the next line when their content does
/// not fit (CSS `display: flex; flex-wrap: wrap`), so buttons and cards grow with large text
/// instead of cutting it off. The children of a line are as tall as its tallest.
class FlexWrap extends MultiChildRenderObjectWidget {
  const FlexWrap({
    super.key,
    required super.children,
    required this.spacing,
    required this.runSpacing,
    this.minChildWidth = 0,
    this.isContentSized = false,
    this.keepsFirstWidth = false,
  });

  final double spacing;
  final double runSpacing;
  final double minChildWidth;

  /// True: the free space is shared on top of each child's own width. False: the children are
  /// equally wide, as far as their content allows.
  final bool isContentSized;

  /// The first child (a label) does not grow.
  final bool keepsFirstWidth;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderFlexWrap(
    spacing: spacing,
    runSpacing: runSpacing,
    minChildWidth: minChildWidth,
    isContentSized: isContentSized,
    keepsFirstWidth: keepsFirstWidth,
    textDirection: Directionality.of(context),
  );

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderFlexWrap).update(
        spacing: spacing,
        runSpacing: runSpacing,
        minChildWidth: minChildWidth,
        isContentSized: isContentSized,
        keepsFirstWidth: keepsFirstWidth,
        textDirection: Directionality.of(context),
      );
}

class _FlexWrapParentData extends ContainerBoxParentData<RenderBox> {}

class _Item {
  _Item(this.box, {required this.base, required this.min, required this.canGrow}) : width = min;

  final RenderBox box;
  final double base;
  final double min;
  final bool canGrow;
  double width;
}

class _RenderFlexWrap extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _FlexWrapParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _FlexWrapParentData> {
  _RenderFlexWrap({
    required this._spacing,
    required this._runSpacing,
    required this._minChildWidth,
    required this._isContentSized,
    required this._keepsFirstWidth,
    required this._textDirection,
  });

  double _spacing;
  double _runSpacing;
  double _minChildWidth;
  bool _isContentSized;
  bool _keepsFirstWidth;
  TextDirection _textDirection;

  void update({
    required double spacing,
    required double runSpacing,
    required double minChildWidth,
    required bool isContentSized,
    required bool keepsFirstWidth,
    required TextDirection textDirection,
  }) {
    _spacing = spacing;
    _runSpacing = runSpacing;
    _minChildWidth = minChildWidth;
    _isContentSized = isContentSized;
    _keepsFirstWidth = keepsFirstWidth;
    _textDirection = textDirection;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _FlexWrapParentData) child.parentData = _FlexWrapParentData();
  }

  List<List<_Item>> _lines(double maxWidth) {
    final lines = <List<_Item>>[[]];
    var used = 0.0;
    for (final (index, box) in getChildrenAsList().indexed) {
      final content = box.getMaxIntrinsicWidth(double.infinity);
      final isLabel = _keepsFirstWidth && index == 0;
      final min = math.min(maxWidth, math.max(content, isLabel ? 0.0 : _minChildWidth));
      final item = _Item(
        box,
        base: _isContentSized || isLabel ? math.min(maxWidth, content) : 0,
        min: min,
        canGrow: !isLabel,
      );
      final gap = lines.last.isEmpty ? 0 : _spacing;
      if (lines.last.isNotEmpty && used + gap + min > maxWidth + precisionErrorTolerance) {
        lines.add([item]);
        used = min;
      } else {
        lines.last.add(item);
        used += gap + min;
      }
    }
    for (final line in lines) {
      _share(line, maxWidth - _spacing * (line.length - 1));
    }
    return lines;
  }

  /// CSS's rule: each growing child gets its base and an equal part of what is left; one that
  /// would be narrower than its minimum gets that, and the others share again.
  void _share(List<_Item> line, double width) {
    final growing = line.where((item) => item.canGrow).toList();
    var left = width;
    for (final item in line) {
      if (!item.canGrow) left -= item.width;
    }
    while (growing.isNotEmpty) {
      final bases = growing.fold(0.0, (sum, item) => sum + item.base);
      final extra = (left - bases) / growing.length;
      final tooNarrow = growing.where((item) => item.base + extra < item.min).toList();
      if (tooNarrow.isEmpty) {
        for (final item in growing) {
          item.width = item.base + extra;
        }
        return;
      }
      for (final item in tooNarrow) {
        left -= item.min;
        growing.remove(item);
      }
    }
  }

  @override
  void performLayout() {
    final maxWidth = constraints.maxWidth;
    var top = 0.0;
    for (final line in _lines(maxWidth)) {
      if (line.isEmpty) continue;
      if (top > 0) top += _runSpacing;
      var height = 0.0;
      for (final item in line) {
        height = math.max(height, item.box.getMaxIntrinsicHeight(item.width));
      }
      var left = 0.0;
      for (final item in line) {
        item.box.layout(BoxConstraints.tightFor(width: item.width, height: height));
        final x = _textDirection == TextDirection.ltr ? left : maxWidth - left - item.width;
        (item.box.parentData! as _FlexWrapParentData).offset = Offset(x, top);
        left += item.width + _spacing;
      }
      top += height;
    }
    size = constraints.constrain(Size(maxWidth, top));
  }

  @override
  void paint(PaintingContext context, Offset offset) => defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
