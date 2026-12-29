import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A [SliverList] for rows of different heights that can be jumped through, as with the thumb of a
/// `ListScrollbar`. A plain one builds every row between the old and the new place, in one frame;
/// this one goes straight to the row that belongs there.
class LongSliverList extends SliverList {
  const LongSliverList({super.key, required super.delegate});

  LongSliverList.builder({super.key, required super.itemBuilder, super.itemCount})
    : super.builder();

  @override
  RenderLongSliverList createRenderObject(BuildContext context) =>
      RenderLongSliverList(childManager: context as SliverMultiBoxAdaptorElement);
}

class RenderLongSliverList extends RenderSliverList {
  RenderLongSliverList({required super.childManager});

  /// Rows this many screens away from those that are built are jumped to. Nearer ones are walked to,
  /// which is exact.
  static const double _jumpAfterScreens = 1;

  /// The same for a list that is laid out for the first time while already scrolled (its page was
  /// built anew): a walk is slower but finds the very row that was there.
  static const double _firstJumpAfterScreens = 10;

  /// This close to the start, the guessed places become true ones ([_correctionNearStart]).
  static const double _startScreens = 3;

  /// Drift below this share of a screen is left to the plain list.
  static const double _smallestDriftScreens = 0.5;

  /// The height of a usual row, once the list was jumped through. It stays the same from then on, so
  /// that a place on the scrollbar always means the same row.
  double? _rowHeight;
  double? _widthOfRowHeight;

  /// Whether the places of the built rows count from a jump, not from the first row.
  bool _isAfterJump = false;

  @override
  void performLayout() {
    if (_widthOfRowHeight != constraints.crossAxisExtent) {
      _widthOfRowHeight = constraints.crossAxisExtent;
      _rowHeight = null;
    }
    _jumpIfFar();
    final correction = _correctionNearStart();
    if (correction != null) {
      geometry = SliverGeometry(scrollOffsetCorrection: correction);
      return;
    }
    super.performLayout();
    _keepLengthSteady();
  }

  double _endOf(RenderBox row) => childScrollOffset(row)! + paintExtentOf(row);

  bool get _hasPlaces {
    for (var row = firstChild; row != null; row = childAfter(row)) {
      if (childScrollOffset(row) == null || !row.hasSize) return false;
    }
    return firstChild != null;
  }

  void _jumpIfFar() {
    final wanted = constraints.scrollOffset + constraints.cacheOrigin;
    final screen = constraints.viewportMainAxisExtent;
    if (firstChild == null) {
      if (wanted <= screen * _firstJumpAfterScreens || !addInitialChild()) return;
      firstChild!.layout(constraints.asBoxConstraints(), parentUsesSize: true);
    } else {
      if (!_hasPlaces) return;
      // A list that is passed as a whole stays at its last row.
      final isFar =
          (indexOf(lastChild!) < childManager.childCount - 1 &&
              wanted > _endOf(lastChild!) + screen * _jumpAfterScreens) ||
          wanted < childScrollOffset(firstChild!)! - screen * _jumpAfterScreens;
      if (!isFar) return;
    }
    final rowHeight = _rowHeight ??= _endOf(lastChild!) / (indexOf(lastChild!) + 1);
    if (rowHeight <= 0) return;
    final index = (wanted / rowHeight).floor().clamp(0, childManager.childCount - 1);
    collectGarbage(childCount, 0);
    addInitialChild(index: index, layoutOffset: index * rowHeight);
    _isAfterJump = index > 0;
  }

  /// After a jump, the rows above were never measured. Close to the start that shows: the list would
  /// have rows left at its top, or run out of them too early. Moves the rows and the scroll position
  /// together, so nothing moves on the screen.
  double? _correctionNearStart() {
    final rowHeight = _rowHeight;
    if (!_isAfterJump || rowHeight == null || !_hasPlaces) return null;
    final first = firstChild!;
    if (indexOf(first) == 0) return null;
    final place = childScrollOffset(first)!;
    final guess = indexOf(first) * rowHeight;
    final screen = constraints.viewportMainAxisExtent;
    if (place > screen * _startScreens && guess > screen * _startScreens) return null;
    final drift = guess - place;
    if (drift.abs() < screen * _smallestDriftScreens) return null;
    if (constraints.scrollOffset + drift < 0) return null;
    for (RenderBox? row = first; row != null; row = childAfter(row)) {
      (row.parentData! as SliverMultiBoxAdaptorParentData).layoutOffset =
          childScrollOffset(row)! + drift;
    }
    return drift;
  }

  /// The rows below count with the usual height. A plain list takes the average of the rows on
  /// the screen, so its length, and with it the thumb, changes all the time.
  void _keepLengthSteady() {
    final laidOut = geometry!;
    if (laidOut.scrollOffsetCorrection != null || firstChild == null) return;
    if (indexOf(firstChild!) == 0) _isAfterJump = false;
    final last = lastChild!;
    final rowsBelow = childManager.childCount - 1 - indexOf(last);
    if (rowsBelow <= 0) return;
    final end = _endOf(last);
    final rowHeight = _rowHeight ?? end / (indexOf(last) + 1);
    final length = end + rowsBelow * rowHeight;
    geometry = SliverGeometry(
      scrollExtent: length,
      paintExtent: laidOut.paintExtent,
      cacheExtent: laidOut.cacheExtent,
      maxPaintExtent: length,
      hasVisualOverflow: laidOut.hasVisualOverflow,
    );
  }
}
