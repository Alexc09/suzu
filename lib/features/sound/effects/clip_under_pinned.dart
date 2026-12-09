import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Paints [sliver] only below a pinned header before it, so what scrolls up under the header
/// never shows around its round corners or in its margin (bug hunt 2026-12-09: the tiles' edges
/// showed under EQ & FX's pinned "Effects" bar). Vertical lists that grow downwards only.
class ClipUnderPinned extends SingleChildRenderObjectWidget {
  const ClipUnderPinned({super.key, required Widget sliver}) : super(child: sliver);

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderClipUnderPinned();
}

class _RenderClipUnderPinned extends RenderProxySliver {
  final _clipLayer = LayerHandle<ClipRectLayer>();

  @override
  void paint(PaintingContext context, Offset offset) {
    assert(
      constraints.axisDirection == AxisDirection.down,
      'ClipUnderPinned clips the top of a list that grows downwards.',
    );
    final child = this.child;
    final overlap = constraints.overlap;
    if (child == null || !child.geometry!.visible || overlap <= 0) {
      _clipLayer.layer = null;
      super.paint(context, offset);
      return;
    }
    final paintExtent = child.geometry!.paintExtent;
    final top = overlap < paintExtent ? overlap : paintExtent;
    final below = Rect.fromLTRB(0, top, constraints.crossAxisExtent, paintExtent);
    _clipLayer.layer = context.pushClipRect(
      needsCompositing,
      offset,
      below,
      super.paint,
      oldLayer: _clipLayer.layer,
    );
  }

  @override
  void dispose() {
    _clipLayer.layer = null;
    super.dispose();
  }
}
