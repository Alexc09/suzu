import 'package:flutter/widgets.dart';

import '../../../core/widgets/long_sliver_list.dart';

/// A lazy list whose rows can slide to a new place, with one of them lifted: it follows the finger
/// and lies over the others. Rows need keys, so that each keeps its own box when it moves.
///
/// Only painting moves. A lifted row keeps its place in the list, which is the gap.
class SongOrderSliver extends LongSliverList {
  const SongOrderSliver({super.key, required super.delegate});

  @override
  RenderSongOrderSliver createRenderObject(BuildContext context) =>
      RenderSongOrderSliver(childManager: context as SliverMultiBoxAdaptorElement);
}

/// A row on its way: it was seen [from] below its place.
typedef _Slide = ({double from, Duration start});

class RenderSongOrderSliver extends RenderLongSliverList {
  RenderSongOrderSliver({required super.childManager});

  static const Duration slideDuration = Duration(milliseconds: 220);
  static const Curve _slideCurve = Cubic(0.2, 0.9, 0.3, 1);
  static const double _smallestSlide = 0.5;

  final Map<RenderBox, _Slide> _slides = {};

  /// Where each row was seen before the change that the next layout shows.
  Map<RenderBox, double>? _seenAt;
  Duration _now = Duration.zero;

  RenderBox? _lifted;
  double _liftedTop = 0;

  /// The row that was let go last: it lies over the others until it is in its place.
  RenderBox? _settling;

  bool get isMoving => _lifted != null || _seenAt != null || _slides.isNotEmpty;

  /// The lifted row; null when it has left the list.
  RenderBox? get lifted => _lifted?.parent == this ? _lifted : null;

  Iterable<RenderBox> get _rows sync* {
    for (var row = firstChild; row != null; row = childAfter(row)) {
      yield row;
    }
  }

  /// The row at [index], if it is built.
  RenderBox? rowAt(int index) {
    for (final row in _rows) {
      if (indexOf(row) == index) return row;
    }
    return null;
  }

  /// The top of [row]'s place, from the start of the list.
  double placeOf(RenderBox row) => childScrollOffset(row)!;

  double _seenTop(RenderBox row) => placeOf(row) + _shiftOf(row);

  double _shiftOf(RenderBox row) {
    if (row == _lifted) return _liftedTop - placeOf(row);
    final slide = _slides[row];
    if (slide == null) return 0;
    final share = (_now - slide.start).inMicroseconds / slideDuration.inMicroseconds;
    return slide.from * (1 - _slideCurve.transform(share.clamp(0, 1)));
  }

  /// Takes [row] up where it is seen now, and returns that place.
  double lift(RenderBox row) {
    _liftedTop = _seenTop(row);
    _slides.remove(row);
    _settling = null;
    _lifted = row;
    markNeedsPaint();
    return _liftedTop;
  }

  void moveLifted(double top) {
    if (top == _liftedTop) return;
    _liftedTop = top;
    markNeedsPaint();
  }

  /// Lets the lifted row go: it slides to its place, or is there at once.
  void release({required bool slides}) {
    final row = lifted;
    final from = row == null ? 0.0 : _shiftOf(row);
    _lifted = null;
    if (row != null && slides) {
      _settling = row;
      _slides[row] = (from: from, start: _now);
    }
    markNeedsPaint();
  }

  /// Call before the rows change places: each then slides there from where it is seen now.
  void slideToNewPlaces() => _seenAt ??= {for (final row in _rows) row: _seenTop(row)};

  /// [now] only ever grows while [isMoving].
  void tick(Duration now) {
    _now = now;
    if (_slides.isEmpty) return;
    _slides.removeWhere((row, slide) => row.parent != this || now - slide.start >= slideDuration);
    if (!_slides.containsKey(_settling)) _settling = null;
    markNeedsPaint();
  }

  @override
  void performLayout() {
    super.performLayout();
    final seenAt = _seenAt;
    if (seenAt == null || geometry!.scrollOffsetCorrection != null) return;
    _seenAt = null;
    for (final row in _rows) {
      final seen = seenAt[row];
      if (seen == null || row == _lifted) continue;
      final from = seen - placeOf(row);
      final running = _slides[row];
      // A row whose place did not change goes on as it was.
      if (running != null && (from - _shiftOf(row)).abs() < _smallestSlide) continue;
      if (from.abs() < _smallestSlide) {
        _slides.remove(row);
      } else {
        _slides[row] = (from: from, start: _now);
      }
    }
  }

  /// Painting, touches and what a screen reader is told all go by this.
  @override
  double childMainAxisPosition(RenderBox child) =>
      super.childMainAxisPosition(child) + _shiftOf(child);

  @override
  void paint(PaintingContext context, Offset offset) {
    final top = lifted ?? _settling;
    if (top == null || top.parent != this) return super.paint(context, offset);
    assert(constraints.axisDirection == AxisDirection.down);
    void paintRow(RenderBox row) {
      final y = childMainAxisPosition(row);
      if (y < constraints.remainingPaintExtent && y + row.size.height > 0) {
        context.paintChild(row, offset + Offset(0, y));
      }
    }

    for (final row in _rows) {
      if (row != top) paintRow(row);
    }
    paintRow(top);
  }
}
