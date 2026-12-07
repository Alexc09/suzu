import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Now playing's cover mode as one column: [top], a square [cover], then [bottom]. The cover
/// takes the height left over in [viewportHeight] after the other two and the gaps, so the whole
/// page fits the screen without scrolling (on a Galaxy S23 with 3-button navigation the quick
/// actions were below the edge, 2026-12-06). It is never larger than the width or [maxCoverSize],
/// and never smaller than [minCoverSize]: on a very small screen or at a big font size the column
/// grows past [viewportHeight] and the page scrolls. With extra height [bottom] stays at the
/// bottom, and the cover stands in the middle of its room (design `.np-cover-wrap`).
class CoverFitLayout extends MultiChildRenderObjectWidget {
  CoverFitLayout({
    super.key,
    required Widget top,
    required Widget cover,
    required Widget bottom,
    required this.viewportHeight,
    required this.maxCoverSize,
    required this.minCoverSize,
    required this.gapAboveCover,
    required this.gapBelowCover,
  }) : super(children: [top, cover, bottom]);

  final double viewportHeight;
  final double maxCoverSize;
  final double minCoverSize;
  final double gapAboveCover;
  final double gapBelowCover;

  @override
  RenderCoverFitLayout createRenderObject(BuildContext context) => RenderCoverFitLayout(
    viewportHeight: viewportHeight,
    maxCoverSize: maxCoverSize,
    minCoverSize: minCoverSize,
    gapAboveCover: gapAboveCover,
    gapBelowCover: gapBelowCover,
  );

  @override
  void updateRenderObject(BuildContext context, RenderCoverFitLayout renderObject) {
    renderObject
      ..viewportHeight = viewportHeight
      ..maxCoverSize = maxCoverSize
      ..minCoverSize = minCoverSize
      ..gapAboveCover = gapAboveCover
      ..gapBelowCover = gapBelowCover;
  }
}

class _CoverFitParentData extends ContainerBoxParentData<RenderBox> {}

class RenderCoverFitLayout extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _CoverFitParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _CoverFitParentData> {
  RenderCoverFitLayout({
    required this._viewportHeight,
    required this._maxCoverSize,
    required this._minCoverSize,
    required this._gapAboveCover,
    required this._gapBelowCover,
  });

  double _viewportHeight;
  set viewportHeight(double value) {
    if (value == _viewportHeight) return;
    _viewportHeight = value;
    markNeedsLayout();
  }

  double _maxCoverSize;
  set maxCoverSize(double value) {
    if (value == _maxCoverSize) return;
    _maxCoverSize = value;
    markNeedsLayout();
  }

  double _minCoverSize;
  set minCoverSize(double value) {
    if (value == _minCoverSize) return;
    _minCoverSize = value;
    markNeedsLayout();
  }

  double _gapAboveCover;
  set gapAboveCover(double value) {
    if (value == _gapAboveCover) return;
    _gapAboveCover = value;
    markNeedsLayout();
  }

  double _gapBelowCover;
  set gapBelowCover(double value) {
    if (value == _gapBelowCover) return;
    _gapBelowCover = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _CoverFitParentData) child.parentData = _CoverFitParentData();
  }

  (RenderBox top, RenderBox cover, RenderBox bottom) get _parts {
    assert(childCount == 3, 'CoverFitLayout needs exactly top, cover and bottom');
    final top = firstChild!;
    final cover = childAfter(top)!;
    return (top, cover, childAfter(cover)!);
  }

  /// The cover's side for [width] when the other parts are [otherHeight] high together.
  double _coverSize(double width, double otherHeight) {
    final spare = _viewportHeight - otherHeight - _gapAboveCover - _gapBelowCover;
    final largest = min(width, _maxCoverSize);
    return max(min(spare, largest), min(_minCoverSize, largest));
  }

  @override
  void performLayout() {
    final width = constraints.maxWidth;
    assert(width.isFinite, 'CoverFitLayout needs a bounded width');
    final (top, cover, bottom) = _parts;
    final partConstraints = BoxConstraints(maxWidth: width);
    top.layout(partConstraints, parentUsesSize: true);
    bottom.layout(partConstraints, parentUsesSize: true);
    final coverSize = _coverSize(width, top.size.height + bottom.size.height);
    cover.layout(BoxConstraints.tight(Size.square(coverSize)));

    var y = 0.0;
    void place(RenderBox child, Size childSize, {double gapBelow = 0}) {
      (child.parentData! as _CoverFitParentData).offset = Offset((width - childSize.width) / 2, y);
      y += childSize.height + gapBelow;
    }

    place(top, top.size, gapBelow: _gapAboveCover);
    final spare = max(
      0.0,
      _viewportHeight - y - coverSize - _gapBelowCover - bottom.size.height,
    );
    y += spare / 2;
    place(cover, Size.square(coverSize), gapBelow: _gapBelowCover + spare / 2);
    place(bottom, bottom.size);
    size = constraints.constrain(Size(width, max(y, _viewportHeight)));
  }

  @override
  double computeMinIntrinsicHeight(double width) {
    final (top, _, bottom) = _parts;
    final otherHeight = top.getMinIntrinsicHeight(width) + bottom.getMinIntrinsicHeight(width);
    return otherHeight + _gapAboveCover + _gapBelowCover + _coverSize(width, otherHeight);
  }

  @override
  double computeMaxIntrinsicHeight(double width) =>
      max(computeMinIntrinsicHeight(width), _viewportHeight);

  @override
  double computeMinIntrinsicWidth(double height) {
    final (top, _, bottom) = _parts;
    return max(
      top.getMinIntrinsicWidth(double.infinity),
      bottom.getMinIntrinsicWidth(double.infinity),
    );
  }

  @override
  double computeMaxIntrinsicWidth(double height) {
    final (top, _, bottom) = _parts;
    return max(
      top.getMaxIntrinsicWidth(double.infinity),
      bottom.getMaxIntrinsicWidth(double.infinity),
    );
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) => defaultPaint(context, offset);
}
