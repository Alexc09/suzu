import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// The bar's and the note's distance from the sides.
const _side = 12.0;
const _noteTop = 10.0;
const _townUnderNote = 10.0;
const _townTop = 14.0;
const _townAboveBar = 14.0;
const _barBottom = 12.0;

/// The least room the town leaves for the bar and what is under it.
const _smallestBarRoom = 150.0;

/// Sideways: the note and the bar stand in a column beside the town.
const _columnWidth = 320.0;

enum MapStagePart { grass, town, birds, note, bar }

/// Places the parts of the map's page. The town gets the room between the note at the top and the
/// bar at the bottom, whose heights follow the text size, but at least [minTownHeight]: with less
/// room the stage grows higher than its own minimum height, and its scroll view scrolls.
class MapStageLayout extends SlottedMultiChildRenderObjectWidget<MapStagePart, RenderBox> {
  const MapStageLayout({
    super.key,
    required this.isSideways,
    required this.minTownHeight,
    required this.bottomPadding,
    required this.grass,
    required this.town,
    required this.birds,
    required this.note,
    required this.bar,
  });

  final bool isSideways;
  final double minTownHeight;

  /// The mini player and the tabs, which lie over the stage.
  final double bottomPadding;

  /// [grass] and [birds] cover the whole stage.
  final Widget grass;
  final Widget town;
  final Widget? birds;
  final Widget? note;
  final Widget bar;

  @override
  Iterable<MapStagePart> get slots => MapStagePart.values;

  @override
  Widget? childForSlot(MapStagePart slot) => switch (slot) {
    MapStagePart.grass => grass,
    MapStagePart.town => town,
    MapStagePart.birds => birds,
    MapStagePart.note => note,
    MapStagePart.bar => bar,
  };

  @override
  SlottedContainerRenderObjectMixin<MapStagePart, RenderBox> createRenderObject(
    BuildContext context,
  ) => RenderMapStage(isSideways, minTownHeight, bottomPadding);

  @override
  void updateRenderObject(BuildContext context, RenderMapStage renderObject) =>
      renderObject.update(isSideways, minTownHeight, bottomPadding);
}

class RenderMapStage extends RenderBox
    with SlottedContainerRenderObjectMixin<MapStagePart, RenderBox> {
  RenderMapStage(this._isSideways, this._minTownHeight, this._bottomPadding);

  bool _isSideways;
  double _minTownHeight;
  double _bottomPadding;

  void update(bool isSideways, double minTownHeight, double bottomPadding) {
    if (isSideways == _isSideways &&
        minTownHeight == _minTownHeight &&
        bottomPadding == _bottomPadding) {
      return;
    }
    _isSideways = isSideways;
    _minTownHeight = minTownHeight;
    _bottomPadding = bottomPadding;
    markNeedsLayout();
  }

  /// Bottom to top.
  Iterable<RenderBox> get _painted => MapStagePart.values.map(childForSlot).nonNulls;

  static Offset _offsetOf(RenderBox part) => (part.parentData! as BoxParentData).offset;

  void _place(RenderBox part, Offset offset) => (part.parentData! as BoxParentData).offset = offset;

  @override
  void performLayout() {
    final width = constraints.maxWidth;
    final cardWidth = _isSideways ? _columnWidth : math.max(0.0, width - _side * 2);
    final cardLeft = width - _side - cardWidth;
    final card = BoxConstraints.tightFor(width: cardWidth);
    final note = childForSlot(MapStagePart.note)?..layout(card, parentUsesSize: true);
    final bar = childForSlot(MapStagePart.bar)!..layout(card, parentUsesSize: true);
    final noteBottom = note == null ? null : _noteTop + note.size.height;
    if (note != null) _place(note, Offset(cardLeft, _noteTop));

    final Rect townBox;
    final double height;
    if (_isSideways) {
      final barTop = noteBottom == null ? _noteTop : noteBottom + _townUnderNote;
      _place(bar, Offset(cardLeft, barTop));
      final underTown = _bottomPadding + _townAboveBar;
      height = [
        constraints.minHeight,
        _townTop + _minTownHeight + underTown,
        barTop + bar.size.height + _barBottom + _bottomPadding,
      ].reduce(math.max);
      townBox = Rect.fromLTRB(0, _townTop, cardLeft - _side, height - underTown);
    } else {
      final top = noteBottom == null ? _townTop : noteBottom + _townUnderNote;
      final barRoom = bar.size.height + _barBottom + _bottomPadding;
      final underTown = math.max(barRoom, _smallestBarRoom) + _townAboveBar;
      height = math.max(constraints.minHeight, top + _minTownHeight + underTown);
      _place(bar, Offset(cardLeft, height - barRoom));
      townBox = Rect.fromLTRB(0, top, width, height - underTown);
    }

    size = constraints.constrain(Size(width, height));
    final town = childForSlot(MapStagePart.town)!..layout(BoxConstraints.tight(townBox.size));
    _place(town, townBox.topLeft);
    childForSlot(MapStagePart.grass)!.layout(BoxConstraints.tight(size));
    childForSlot(MapStagePart.birds)?.layout(BoxConstraints.tight(size));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    for (final part in _painted) {
      context.paintChild(part, offset + _offsetOf(part));
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (final part in _painted.toList().reversed) {
      final isHit = result.addWithPaintOffset(
        offset: _offsetOf(part),
        position: position,
        hitTest: (result, position) => part.hitTest(result, position: position),
      );
      if (isHit) return true;
    }
    return false;
  }
}
