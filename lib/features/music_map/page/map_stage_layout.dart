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
/// bar at the bottom, whose heights follow the text size, but at least [leastStageHeight]. It may
/// take more, and keeps its room when the bar changes: then the stage grows higher than its own
/// minimum height, and its scroll view scrolls.
///
/// An open neighbourhood has a box of its own, with room for its own bar. The town keeps its box
/// meanwhile, so that it does not change behind it; the stage is as high as [isOpen] needs.
class MapStageLayout extends SlottedMultiChildRenderObjectWidget<MapStagePart, RenderBox> {
  const MapStageLayout({
    super.key,
    required this.isSideways,
    required this.textScale,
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

  /// The size of the text, as a multiple of the normal one.
  final double textScale;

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
  ) => RenderMapStage(isSideways, textScale, bottomPadding, isOpen);

  @override
  void updateRenderObject(BuildContext context, RenderMapStage renderObject) =>
      renderObject.update(isSideways, textScale, bottomPadding, isOpen);
}

class RenderMapStage extends RenderBox
    with SlottedContainerRenderObjectMixin<MapStagePart, RenderBox> {
  RenderMapStage(this._isSideways, this._textScale, this._bottomPadding, this._isOpen);

  bool _isSideways;
  double _textScale;
  double _bottomPadding;
  bool _isOpen;

  void update(bool isSideways, double textScale, double bottomPadding, bool isOpen) {
    if (isSideways == _isSideways &&
        textScale == _textScale &&
        bottomPadding == _bottomPadding &&
        isOpen == _isOpen) {
      return;
    }
    _isSideways = isSideways;
    _textScale = textScale;
    _bottomPadding = bottomPadding;
    _isOpen = isOpen;
    markNeedsLayout();
  }

  /// The room the town has now, and for what page it was worked out.
  ({BoxConstraints page, double width, double top, double textScale, double bottom, double room})?
  _townRoom;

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

    final leastHeight = leastStageHeight(signGrowth(_textScale));

    /// Places [bar], and [part] beside or over it, which has all the room there is and may [grow]
    /// higher. Gives the height the stage needs for both.
    double place(RenderBox part, RenderBox bar, {required bool grow}) {
      bar.layout(card, parentUsesSize: true);
      final underNote = noteBottom == null ? null : noteBottom + _townUnderNote;
      final top = _isSideways ? _townTop : underNote ?? _townTop;
      final barTop = underNote ?? _noteTop;
      final barRoom = bar.size.height + _barBottom + _bottomPadding;
      final under =
          _townAboveBar + (_isSideways ? _bottomPadding : math.max(barRoom, _smallestBarRoom));
      final least = _isSideways
          ? math.max(constraints.minHeight, barTop + barRoom)
          : constraints.minHeight;
      var room = math.max(leastHeight, least - top - under);
      if (grow) {
        // The card of a walk is higher than the bar: the town must not move for it.
        final last = _townRoom;
        if (last != null &&
            last.page == constraints &&
            last.width == townWidth &&
            last.top == top &&
            last.textScale == _textScale &&
            last.bottom == _bottomPadding) {
          room = last.room;
        } else {
          _townRoom = (
            page: constraints,
            width: townWidth,
            top: top,
            textScale: _textScale,
            bottom: _bottomPadding,
            room: room,
          );
        }
      }
      part.layout(
        BoxConstraints(
          minWidth: townWidth,
          maxWidth: townWidth,
          minHeight: room,
          maxHeight: grow ? double.infinity : room,
        ),
        parentUsesSize: true,
      );
      _place(part, Offset(0, top));
      final height = math.max(least, top + part.size.height + under);
      _place(bar, Offset(cardLeft, _isSideways ? barTop : height - barRoom));
      return height;
    }

    var height = place(
      childForSlot(MapStagePart.town)!,
      childForSlot(MapStagePart.bar)!,
      grow: true,
    );
    if (childForSlot(MapStagePart.insideBar) case final insideBar?) {
      final inside = place(childForSlot(MapStagePart.inside)!, insideBar, grow: false);
      if (_isOpen) height = inside;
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
