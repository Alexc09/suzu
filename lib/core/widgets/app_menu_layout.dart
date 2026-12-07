import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../glass/glass.dart';

/// Where a menu rests (design tonal-chrome.js `place`): 6 below the pressed spot with the end
/// edges lined up, above it when it would reach the bars at the bottom, always on the screen.
Rect menuRestingPlace({
  required Size screen,
  required Rect spot,
  required Size menu,
  required double topInset,
  required double barsHeight,
  required TextDirection textDirection,
}) {
  const gap = 6.0;
  const sideGap = 12.0;
  const edgeGap = 8.0;
  final double wantedLeft = textDirection == TextDirection.ltr
      ? math.min(spot.right, screen.width - sideGap) - menu.width
      : math.max(spot.left, sideGap);
  final left = wantedLeft.clamp(edgeGap, math.max(edgeGap, screen.width - menu.width - edgeGap));
  final highest = topInset + edgeGap;
  final above = spot.top - gap - menu.height;
  var top = spot.bottom + gap;
  if (top + menu.height > screen.height - barsHeight - edgeGap && above > highest) {
    top = above;
  } else if (top + menu.height > screen.height - edgeGap) {
    top = math.max(highest, screen.height - edgeGap - menu.height);
  }
  return Offset(left.toDouble(), top) & menu;
}

/// How far the menu has come out of its spot: its length runs ahead, its width follows.
@immutable
class MenuGrowth {
  const MenuGrowth({required this.length, required this.width});

  static const full = MenuGrowth(length: 1, width: 1);

  final double length;
  final double width;

  MenuGrowth scaled(double share) => MenuGrowth(length: length * share, width: width * share);

  Rect between(Rect spot, Rect menu) => Rect.fromLTRB(
    spot.left + (menu.left - spot.left) * width,
    spot.top + (menu.top - spot.top) * length,
    spot.right + (menu.right - spot.right) * width,
    spot.bottom + (menu.bottom - spot.bottom) * length,
  );

  /// The corners stay round until the menu has room (GlassPane keeps them within its size).
  double radius(Rect spot) {
    final menuRadius = GlassKind.menu.radius;
    final spotRadius = spot.shortestSide / 2;
    final bulge =
        _bulge * math.sin(math.pi * length.clamp(0, 1)) * (1 - width.clamp(0, 1).toDouble());
    return math.max(menuRadius, spotRadius + (menuRadius - spotRadius) * length + bulge);
  }

  static const double _bulge = 60;
}

/// The menu's final place, worked out by [MenuWindow] and read by [MenuHeldStill] inside it.
class MenuPlace {
  Rect rest = Rect.zero;
  Rect window = Rect.zero;
}

/// Lays its child out as a window that grows from [spot] to the menu's resting place.
class MenuWindow extends SingleChildRenderObjectWidget {
  const MenuWindow({
    super.key,
    required this.place,
    required this.growth,
    required this.spot,
    required this.topInset,
    required this.barsHeight,
    required this.textDirection,
    required super.child,
  });

  final MenuPlace place;
  final MenuGrowth growth;
  final Rect spot;
  final double topInset;
  final double barsHeight;
  final TextDirection textDirection;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderMenuWindow(this);

  @override
  void updateRenderObject(BuildContext context, covariant RenderObject renderObject) =>
      (renderObject as _RenderMenuWindow)
        ..config = this
        ..markNeedsLayout();
}

class _RenderMenuWindow extends RenderShiftedBox {
  _RenderMenuWindow(this.config) : super(null);

  MenuWindow config;

  static const double _edgeGap = 8;
  static const double _minWidth = 200;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void performLayout() {
    size = constraints.biggest;
    final child = this.child;
    if (child == null) return;
    final natural = child.getDryLayout(
      BoxConstraints(
        minWidth: math.min(_minWidth, size.width - 2 * _edgeGap),
        maxWidth: size.width - 2 * _edgeGap,
        maxHeight: size.height - config.topInset - 2 * _edgeGap,
      ),
    );
    final rest = menuRestingPlace(
      screen: size,
      spot: config.spot,
      menu: natural,
      topInset: config.topInset,
      barsHeight: config.barsHeight,
      textDirection: config.textDirection,
    );
    final window = config.growth.between(config.spot, rest);
    config.place
      ..rest = rest
      ..window = window;
    child.layout(BoxConstraints.tight(Size(math.max(0, window.width), math.max(0, window.height))));
    (child.parentData! as BoxParentData).offset = window.topLeft;
  }
}

/// Keeps the menu's choices at their final place and size while the window around them grows.
class MenuHeldStill extends SingleChildRenderObjectWidget {
  const MenuHeldStill({super.key, required this.place, required this.growth, required super.child});

  final MenuPlace place;

  /// Only tells when to lay out again.
  final MenuGrowth growth;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderMenuHeldStill(place);

  @override
  void updateRenderObject(BuildContext context, covariant RenderObject renderObject) =>
      (renderObject as _RenderMenuHeldStill)
        ..place = place
        ..markNeedsLayout();
}

class _RenderMenuHeldStill extends RenderShiftedBox {
  _RenderMenuHeldStill(this.place) : super(null);

  MenuPlace place;

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      child?.getDryLayout(constraints) ?? constraints.smallest;

  @override
  void performLayout() {
    size = constraints.biggest;
    final child = this.child;
    if (child == null) return;
    child.layout(BoxConstraints.tight(place.rest.size));
    (child.parentData! as BoxParentData).offset = place.rest.topLeft - place.window.topLeft;
  }
}
