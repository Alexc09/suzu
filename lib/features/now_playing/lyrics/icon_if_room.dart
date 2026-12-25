import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

enum IconIfRoomPart { icon, words }

/// An icon over words that shows only while both fit in [room]: on a phone held sideways the words
/// and their button need the height more than the picture does.
class IconIfRoom extends SlottedMultiChildRenderObjectWidget<IconIfRoomPart, RenderBox> {
  const IconIfRoom({
    super.key,
    required this.room,
    required this.gap,
    required this.icon,
    required this.words,
  });

  final double room;

  /// Between the icon and the words.
  final double gap;
  final Widget icon;
  final Widget words;

  @override
  Iterable<IconIfRoomPart> get slots => IconIfRoomPart.values;

  @override
  Widget childForSlot(IconIfRoomPart slot) => switch (slot) {
    IconIfRoomPart.icon => icon,
    IconIfRoomPart.words => words,
  };

  @override
  SlottedContainerRenderObjectMixin<IconIfRoomPart, RenderBox> createRenderObject(
    BuildContext context,
  ) => _RenderIconIfRoom(room, gap);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderIconIfRoom).setRoom(room, gap);
}

class _RenderIconIfRoom extends RenderBox
    with SlottedContainerRenderObjectMixin<IconIfRoomPart, RenderBox> {
  _RenderIconIfRoom(this._room, this._gap);

  double _room;
  double _gap;
  bool _showsIcon = true;

  void setRoom(double room, double gap) {
    if (room == _room && gap == _gap) return;
    _room = room;
    _gap = gap;
    markNeedsLayout();
  }

  RenderBox get _icon => childForSlot(IconIfRoomPart.icon)!;
  RenderBox get _words => childForSlot(IconIfRoomPart.words)!;

  Iterable<RenderBox> get _shown => [if (_showsIcon) _icon, _words];

  static Offset _placeOf(RenderBox child) => (child.parentData! as BoxParentData).offset;

  @override
  void performLayout() {
    final loose = constraints.loosen();
    _icon.layout(loose, parentUsesSize: true);
    _words.layout(loose, parentUsesSize: true);
    final aboveWords = _icon.size.height + _gap;
    _showsIcon = aboveWords + _words.size.height <= _room;
    final top = _showsIcon ? aboveWords : 0.0;
    size = constraints.constrain(Size(_words.size.width, top + _words.size.height));
    double centered(RenderBox child) => (size.width - child.size.width) / 2;
    (_icon.parentData! as BoxParentData).offset = Offset(centered(_icon), 0);
    (_words.parentData! as BoxParentData).offset = Offset(centered(_words), top);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    for (final child in _shown) {
      context.paintChild(child, offset + _placeOf(child));
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintOffset(
        offset: _placeOf(_words),
        position: position,
        hitTest: (result, position) => _words.hitTest(result, position: position),
      );

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) => _shown.forEach(visitor);
}
