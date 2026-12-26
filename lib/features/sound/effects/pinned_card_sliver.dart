import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A box that scrolls up to the top of its list and then stays there, as with [PinnedHeaderSliver].
/// Vertical lists that grow downwards only.
///
/// [PinnedHeaderSliver] gives its box another parent in the screen reader's tree the moment it is
/// pinned. The iPhone side of Flutter 3.44.1 can lose the box's parent then (`setChildren` in
/// SemanticsObject.mm takes it away from a part that the new parent already has), and VoiceOver
/// finds the box at the top left of the screen. This one keeps its parent.
class PinnedCardSliver extends SingleChildRenderObjectWidget {
  const PinnedCardSliver({super.key, required Widget super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderPinnedCardSliver();
}

class _RenderPinnedCardSliver extends RenderSliverSingleBoxAdapter {
  @override
  double childMainAxisPosition(RenderBox child) => 0;

  @override
  void performLayout() {
    final constraints = this.constraints;
    assert(
      constraints.axisDirection == AxisDirection.down,
      'PinnedCardSliver pins to the top of a list that grows downwards.',
    );
    final child = this.child!..layout(constraints.asBoxConstraints(), parentUsesSize: true);
    final height = child.size.height;
    geometry = SliverGeometry(
      scrollExtent: height,
      paintOrigin: constraints.overlap,
      paintExtent: math.min(height, constraints.remainingPaintExtent - constraints.overlap),
      layoutExtent: (height - constraints.scrollOffset).clamp(0, constraints.remainingPaintExtent),
      maxPaintExtent: height,
      maxScrollObstructionExtent: height,
      cacheExtent: calculateCacheOffset(constraints, from: 0, to: height),
      hasVisualOverflow: true,
    );
  }
}
