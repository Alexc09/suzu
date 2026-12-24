import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Shows [child], the last part of a scrolled page, where it is when the page is at its end, however
/// far the page has scrolled. Only the painting moves: nothing is laid out again.
class PinnedFoot extends SingleChildRenderObjectWidget {
  const PinnedFoot({super.key, required this.scroll, required Widget super.child});

  /// Null: [child] scrolls with the page.
  final ScrollController? scroll;

  @override
  RenderPinnedFoot createRenderObject(BuildContext context) => RenderPinnedFoot(scroll);

  @override
  void updateRenderObject(BuildContext context, RenderPinnedFoot renderObject) =>
      renderObject.scroll = scroll;
}

class RenderPinnedFoot extends RenderProxyBox {
  RenderPinnedFoot(this._scroll);

  ScrollController? _scroll;
  set scroll(ScrollController? scroll) {
    if (scroll == _scroll) return;
    if (attached) {
      _scroll?.removeListener(_onScroll);
      scroll?.addListener(_onScroll);
    }
    _scroll = scroll;
    _onScroll();
  }

  void _onScroll() {
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _scroll?.addListener(_onScroll);
  }

  @override
  void detach() {
    _scroll?.removeListener(_onScroll);
    super.detach();
  }

  Offset get _shift {
    final scroll = _scroll;
    if (scroll == null || !scroll.hasClients) return Offset.zero;
    return Offset(0, scroll.offset - scroll.position.maxScrollExtent);
  }

  @override
  void paint(PaintingContext context, Offset offset) => super.paint(context, offset + _shift);

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final shift = _shift;
    transform.translateByDouble(shift.dx, shift.dy, 0, 1);
  }

  /// Without the check that [position] is in the box: what shows is somewhere else.
  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) => result.addWithPaintOffset(
    offset: _shift,
    position: position,
    hitTest: (result, position) => child?.hitTest(result, position: position) ?? false,
  );
}
