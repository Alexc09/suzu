import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../town/town_height.dart';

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

enum MapStagePart { grass, town, inside, birds, note, bar, insideBar }

/// Places the parts of the map's page. The town gets the room between the note at the top and the
/// bar at the bottom, whose heights follow the text size, but at least [leastTownHeight]: with
/// less room the stage grows higher than its own minimum height, and its scroll view scrolls.
///
/// An open neighbourhood has a box of its own, with room for its own bar. The town keeps its box
/// meanwhile, so that it does not change behind it; the stage is as high as [isOpen] needs.
class MapStageLayout extends SlottedMultiChildRenderObjectWidget<MapStagePart, RenderBox> {
  const MapStageLayout({
    super.key,
    required this.isSideways,
    required this.townPlaces,
    required this.signGrowth,
    required this.bottomPadding,
    required this.isOpen,
    required this.grass,
    required this.town,
    required this.inside,
    required this.birds,
    required this.note,
    required this.bar,
    required this.insideBar,
  });

  final bool isSideways;

  /// The neighbourhoods of the town, and how far their signs' text has grown ([leastTownHeight]).
  final int townPlaces;
  final double signGrowth;

  /// The mini player and the tabs, which lie over the stage.
  final double bottomPadding;

  /// Whether a neighbourhood is open.
  final bool isOpen;

  /// [grass] and [birds] cover the whole stage.
  final Widget grass;
  final Widget town;

  /// The open neighbourhood; null with [insideBar].
  final Widget? inside;
  final Widget? birds;
  final Widget? note;
  final Widget bar;
  final Widget? insideBar;

  @override
  Iterable<MapStagePart> get slots => MapStagePart.values;

  @override
  Widget? childForSlot(MapStagePart slot) => switch (slot) {
    MapStagePart.grass => grass,
    MapStagePart.town => town,
    MapStagePart.inside => inside,
    MapStagePart.birds => birds,
    MapStagePart.note => note,
    MapStagePart.bar => bar,
    MapStagePart.insideBar => insideBar,
  };

  @override
  SlottedContainerRenderObjectMixin<MapStagePart, RenderBox> createRenderObject(
    BuildContext context,
  ) => RenderMapStage(isSideways, townPlaces, signGrowth, bottomPadding, isOpen);

  @override
  void updateRenderObject(BuildContext context, RenderMapStage renderObject) =>
      renderObject.update(isSideways, townPlaces, signGrowth, bottomPadding, isOpen);
}

class RenderMapStage extends RenderBox
    with SlottedContainerRenderObjectMixin<MapStagePart, RenderBox> {
  RenderMapStage(
    this._isSideways,
    this._townPlaces,
    this._signGrowth,
    this._bottomPadding,
    this._isOpen,
  );

  bool _isSideways;
  int _townPlaces;
  double _signGrowth;
  double _bottomPadding;
  bool _isOpen;

  void update(
    bool isSideways,
    int townPlaces,
    double signGrowth,
    double bottomPadding,
    bool isOpen,
  ) {
    if (isSideways == _isSideways &&
        townPlaces == _townPlaces &&
        signGrowth == _signGrowth &&
        bottomPadding == _bottomPadding &&
        isOpen == _isOpen) {
      return;
    }
    _isSideways = isSideways;
    _townPlaces = townPlaces;
    _signGrowth = signGrowth;
    _bottomPadding = bottomPadding;
    _isOpen = isOpen;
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
    final noteBottom = note == null ? null : _noteTop + note.size.height;
    if (note != null) _place(note, Offset(cardLeft, _noteTop));

    final townWidth = _isSideways ? cardLeft - _side : width;

    /// Places [bar] and gives the box beside or over it, at least [leastHeight] high, and the height
    /// the stage needs for both.
    ({Rect box, double height}) placeOver(RenderBox bar, double leastHeight) {
      bar.layout(card, parentUsesSize: true);
      if (_isSideways) {
        final barTop = noteBottom == null ? _noteTop : noteBottom + _townUnderNote;
        _place(bar, Offset(cardLeft, barTop));
        final underTown = _bottomPadding + _townAboveBar;
        final height = [
          constraints.minHeight,
          _townTop + leastHeight + underTown,
          barTop + bar.size.height + _barBottom + _bottomPadding,
        ].reduce(math.max);
        return (box: Rect.fromLTRB(0, _townTop, townWidth, height - underTown), height: height);
      }
      final top = noteBottom == null ? _townTop : noteBottom + _townUnderNote;
      final barRoom = bar.size.height + _barBottom + _bottomPadding;
      final underTown = math.max(barRoom, _smallestBarRoom) + _townAboveBar;
      final height = math.max(constraints.minHeight, top + leastHeight + underTown);
      _place(bar, Offset(cardLeft, height - barRoom));
      return (box: Rect.fromLTRB(0, top, width, height - underTown), height: height);
    }

    void fill(RenderBox part, Rect box) {
      part.layout(BoxConstraints.tight(box.size));
      _place(part, box.topLeft);
    }

    final town = placeOver(
      childForSlot(MapStagePart.bar)!,
      leastTownHeight(places: _townPlaces, width: townWidth, growth: _signGrowth),
    );
    fill(childForSlot(MapStagePart.town)!, town.box);
    var height = town.height;
    if (childForSlot(MapStagePart.insideBar) case final insideBar?) {
      final inside = placeOver(insideBar, leastStageHeight(_signGrowth));
      fill(childForSlot(MapStagePart.inside)!, inside.box);
      if (_isOpen) height = inside.height;
    }
    size = constraints.constrain(Size(width, height));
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
