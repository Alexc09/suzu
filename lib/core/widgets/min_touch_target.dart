import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../theme/app_dimensions.dart';

/// Marks [child] as needing a touch area of at least [minWidth] by [minHeight] without changing
/// its size or the layout. Screen readers get one node as big as the touch area. The extra area works only inside a [MinTouchTargetArea] above it
/// (Flutter hit-tests a box only inside its parents' bounds, so the area is the ancestor with
/// the room, such as a padded row). Use it for the 32 dp chips and links the design draws small.
class MinTouchTarget extends SingleChildRenderObjectWidget {
  const MinTouchTarget({
    super.key,
    super.child,
    this.minWidth = AppSizes.minTouchTarget,
    this.minHeight = AppSizes.minTouchTarget,
  });

  final double minWidth;
  final double minHeight;

  @override
  RenderMinTouchTarget createRenderObject(BuildContext context) =>
      RenderMinTouchTarget(minWidth: minWidth, minHeight: minHeight);

  @override
  void updateRenderObject(BuildContext context, RenderMinTouchTarget renderObject) {
    renderObject
      ..minWidth = minWidth
      ..minHeight = minHeight;
  }
}

class RenderMinTouchTarget extends RenderProxyBox implements _TouchTarget {
  RenderMinTouchTarget({required this.minWidth, required this.minHeight});

  double minWidth;
  double minHeight;

  /// The touch area in this box's own coordinates: the box grown evenly to the minimum size.
  @override
  Rect get touchArea {
    final extraWidth = (minWidth - size.width).clamp(0.0, double.infinity);
    final extraHeight = (minHeight - size.height).clamp(0.0, double.infinity);
    return Rect.fromLTRB(
      -extraWidth / 2,
      -extraHeight / 2,
      size.width + extraWidth / 2,
      size.height + extraHeight / 2,
    );
  }

  @override
  Rect get semanticBounds => touchArea;

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    config
      ..isSemanticBoundary = true
      ..isMergingSemanticsOfDescendants = true;
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(DoubleProperty('minWidth', minWidth));
    properties.add(DoubleProperty('minHeight', minHeight));
  }
}

/// Lets [child] take touches up to [reach] beside it, inside a [MinTouchTargetArea], such as for a
/// slider whose thumb stands out over the end of its line. Nothing changes for screen readers.
class SideTouchReach extends SingleChildRenderObjectWidget {
  const SideTouchReach({super.key, required this.reach, super.child});

  final double reach;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderSideTouchReach(reach);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderSideTouchReach).reach = reach;
}

class _RenderSideTouchReach extends RenderProxyBox implements _TouchTarget {
  _RenderSideTouchReach(this.reach);

  double reach;

  @override
  Rect get touchArea => Rect.fromLTRB(-reach, 0, size.width + reach, size.height);
}

/// A box that also takes touches just outside it.
abstract interface class _TouchTarget implements RenderBox {
  /// In the box's own coordinates.
  Rect get touchArea;
}

/// The ancestor that lets the [MinTouchTarget]s inside it take taps just outside their bounds.
/// A tap that hits no target directly goes to the target whose touch area holds it (the nearest
/// one when two areas overlap); any other tap is hit-tested as usual.
class MinTouchTargetArea extends SingleChildRenderObjectWidget {
  const MinTouchTargetArea({super.key, super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderMinTouchTargetArea();
}

class _RenderMinTouchTargetArea extends RenderProxyBox {
  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!size.contains(position)) return false;
    final nearest = _nearestTarget(position);
    if (nearest == null) return super.hitTest(result, position: position);
    final (target, toTarget) = nearest;
    result.addWithRawTransform(
      transform: toTarget,
      position: position,
      hitTest: (result, inside) => target.hitTest(result, position: inside),
    );
    result.add(BoxHitTestEntry(this, position));
    return true;
  }

  /// The target whose touch area holds [position] but whose box does not, with the transform
  /// from this box into a point inside it. Null when a target's box holds [position] itself (a
  /// direct hit, tested as usual) or no touch area does.
  (_TouchTarget, Matrix4)? _nearestTarget(Offset position) {
    final targets = <_TouchTarget>[];
    void collect(RenderObject child) {
      if (child is _TouchTarget) targets.add(child);
      // What lies in a [SideTouchReach] can have a larger touch area of its own.
      if (child is! RenderMinTouchTarget) child.visitChildren(collect);
    }

    visitChildren(collect);
    (_TouchTarget, Matrix4)? best;
    var bestDistance = double.infinity;
    for (final target in targets) {
      if (!target.hasSize) continue;
      final toTarget = Matrix4.tryInvert(target.getTransformTo(this));
      if (toTarget == null) continue;
      final local = MatrixUtils.transformPoint(toTarget, position);
      final box = Offset.zero & target.size;
      if (box.contains(local)) {
        if (target is _RenderSideTouchReach) continue;
        return null;
      }
      if (!target.touchArea.contains(local)) continue;
      final inside = Offset(
        local.dx.clamp(0.0, target.size.width - _edge),
        local.dy.clamp(0.0, target.size.height - _edge),
      );
      final distance = (inside - local).distance;
      if (distance < bestDistance) {
        bestDistance = distance;
        best = (
          target,
          Matrix4.translationValues(inside.dx - local.dx, inside.dy - local.dy, 0)
            ..multiply(toTarget),
        );
      }
    }
    return best;
  }

  /// How far inside its box a moved tap lands, so the box's own bounds check passes.
  static const double _edge = 0.01;
}
