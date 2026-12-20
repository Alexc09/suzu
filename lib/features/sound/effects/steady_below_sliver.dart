import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A box in a scroll view. When its height changes while it is scrolled out of sight, what is below it
/// stays where it is on screen: a tile never moves under the finger that sets it.
class SteadyBelowSliver extends SingleChildRenderObjectWidget {
  const SteadyBelowSliver({super.key, super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderSteadyBelowSliver();
}

class _RenderSteadyBelowSliver extends RenderSliverToBoxAdapter {
  double? _heightBefore;

  @override
  void performLayout() {
    final heightBefore = _heightBefore;
    super.performLayout();
    final height = _heightBefore = geometry!.scrollExtent;
    if (heightBefore == null || height == heightBefore) return;
    final scrolled = constraints.scrollOffset;
    // A pinned header hides the overlap.
    final isOutOfSight = scrolled > 0 && heightBefore <= scrolled + constraints.overlap;
    if (!isOutOfSight) return;
    geometry = SliverGeometry(scrollOffsetCorrection: math.max(height - heightBefore, -scrolled));
  }
}
