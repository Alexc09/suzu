import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Text that never breaks a word in the middle: when its longest word is wider than the room (large
/// text, a long German or Russian word), the text is drawn just small enough for that word. Every
/// other text stays as it is.
///
/// Flutter counts a text with `maxLines: 1` and "…" as one long word, so it is shrunk to fit whole:
/// right for the app's own short words, wrong for the name of a song or an artist.
class WholeWords extends SingleChildRenderObjectWidget {
  const WholeWords({super.key, required Widget super.child, this.isOn = true}) : isOneLine = false;

  /// The whole text on one line, for a place that cannot grow (the hint of a text field).
  const WholeWords.oneLine({super.key, required Widget super.child})
    : isOneLine = true,
      isOn = true;

  final bool isOneLine;

  /// Off for a name, which ends in "…".
  final bool isOn;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderWholeWords(isOneLine, isOn);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderWholeWords)
        ..isOneLine = isOneLine
        ..isOn = isOn;
}

class _RenderWholeWords extends RenderProxyBox {
  _RenderWholeWords(this._isOneLine, this._isOn);

  bool _isOn;
  set isOn(bool value) {
    if (value == _isOn) return;
    _isOn = value;
    markNeedsLayout();
  }

  bool _isOneLine;
  set isOneLine(bool value) {
    if (value == _isOneLine) return;
    _isOneLine = value;
    markNeedsLayout();
  }

  double _scale = 1;

  /// The width [child] is laid out in, and the scale that brings it back into [maxWidth].
  ({double width, double scale}) _fit(double maxWidth) {
    if (!_isOn) return (width: maxWidth, scale: 1);
    final widest = _isOneLine
        ? child!.getMaxIntrinsicWidth(double.infinity)
        : child!.getMinIntrinsicWidth(double.infinity);
    if (maxWidth <= 0 || widest <= maxWidth) return (width: maxWidth, scale: 1);
    // Rounded up, so the text does not break for a hair's breadth.
    final width = widest.ceilToDouble();
    return (width: width, scale: maxWidth / width);
  }

  BoxConstraints _childConstraints(BoxConstraints room) {
    final (:width, :scale) = _fit(room.maxWidth);
    if (scale == 1) return room;
    return BoxConstraints(minWidth: math.min(room.minWidth / scale, width), maxWidth: width);
  }

  // The text can get smaller, so it asks for no more than its room.
  @override
  double computeMinIntrinsicHeight(double width) => _heightAt(width);

  @override
  double computeMaxIntrinsicHeight(double width) => _heightAt(width);

  double _heightAt(double maxWidth) {
    if (child == null) return 0;
    final (:width, :scale) = _fit(maxWidth);
    return child!.getMaxIntrinsicHeight(width) * scale;
  }

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) {
    if (child == null) return constraints.smallest;
    final size = child!.getDryLayout(_childConstraints(constraints));
    return constraints.constrain(size * _fit(constraints.maxWidth).scale);
  }

  @override
  double? computeDryBaseline(covariant BoxConstraints constraints, TextBaseline baseline) {
    if (child == null) return null;
    final distance = child!.getDryBaseline(_childConstraints(constraints), baseline);
    return distance == null ? null : distance * _fit(constraints.maxWidth).scale;
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    final distance = child?.getDistanceToActualBaseline(baseline);
    return distance == null ? null : distance * _scale;
  }

  @override
  void performLayout() {
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    _scale = _fit(constraints.maxWidth).scale;
    child!.layout(_childConstraints(constraints), parentUsesSize: true);
    size = constraints.constrain(child!.size * _scale);
  }

  Matrix4 get _transform => Matrix4.diagonal3Values(_scale, _scale, 1);

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_scale == 1) {
      layer = null;
      super.paint(context, offset);
      return;
    }
    layer = context.pushTransform(
      needsCompositing,
      offset,
      _transform,
      super.paint,
      oldLayer: layer is TransformLayer ? layer! as TransformLayer : null,
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) => transform.multiply(_transform);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintTransform(
        transform: _transform,
        position: position,
        hitTest: (result, position) => super.hitTestChildren(result, position: position),
      );
}
