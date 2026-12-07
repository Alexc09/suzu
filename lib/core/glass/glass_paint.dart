import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'glass_values.dart';

/// Plain painting shared by the glass pieces and the drops. Nothing here reads what is behind.

/// The shadow and half-dp line around a floating [shape], only outside it: nothing dark may lie
/// under glass.
void paintGlassShadow(
  Canvas canvas,
  RRect shape, {
  required List<BoxShadow> shadows,
  Color? hairline,
}) {
  final box = shape.outerRect;
  var reach = box.inflate(1);
  for (final shadow in shadows) {
    reach = reach.expandToInclude(box.shift(shadow.offset).inflate(shadow.blurRadius * 2));
  }
  canvas
    ..save()
    ..clipPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(reach)
        ..addRRect(shape),
    );
  for (final shadow in shadows) {
    canvas.drawRRect(
      shape.shift(shadow.offset).inflate(shadow.spreadRadius),
      Paint()
        ..color = shadow.color
        // CSS blur radius = 2 × sigma.
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, shadow.blurRadius / 2),
    );
  }
  if (hairline != null) {
    canvas.drawRRect(shape.inflate(GlassLayers.hairlineWidth), Paint()..color = hairline);
  }
  canvas.restore();
}

/// How a drop looks, drawn with gradients and shadows only.
@immutable
class GlassDropLook {
  const GlassDropLook({
    this.top = const Color(0x00000000),
    this.bottom = const Color(0x00000000),
    this.gradientEnd = 1,
    this.ring,
    this.ringWidth = 1,
    this.topLight = const Color(0x00FFFFFF),
    this.edgeLight = const Color(0x00FFFFFF),
    this.hasGlow = false,
    this.shadows = const [],
    this.hairline,
  });

  const GlassDropLook.solid(Color color, {Color? ring, double ringWidth = 1})
    : this(top: color, bottom: color, ring: ring, ringWidth: ringWidth);

  /// The fill, from the top edge to [gradientEnd] of the height.
  final Color top;
  final Color bottom;
  final double gradientEnd;
  final Color? ring;
  final double ringWidth;

  /// The reflection: along the top edge, and along the others.
  final Color topLight;
  final Color edgeLight;

  /// A soft light inside the edge.
  final bool hasGlow;
  final List<BoxShadow> shadows;
  final Color? hairline;

  static const List<BoxShadow> lift = [
    BoxShadow(color: Color(0x38000000), offset: Offset(0, 1), blurRadius: 2),
    BoxShadow(color: Color(0x24000000), offset: Offset(0, 3), blurRadius: 8),
  ];
  static const List<BoxShadow> tabLift = [
    BoxShadow(color: Color(0x1F000000), offset: Offset(0, 2), blurRadius: 8),
  ];

  /// The same look at [share] of its strength.
  GlassDropLook faded(double share) {
    if (share >= 1) return this;
    Color at(Color color) => color.withValues(alpha: color.a * share);
    return GlassDropLook(
      top: at(top),
      bottom: at(bottom),
      gradientEnd: gradientEnd,
      ring: ring == null ? null : at(ring!),
      ringWidth: ringWidth,
      topLight: at(topLight),
      edgeLight: at(edgeLight),
      hasGlow: hasGlow,
      shadows: [for (final shadow in shadows) shadow.copyWith(color: at(shadow.color))],
      hairline: hairline == null ? null : at(hairline!),
    );
  }

  void paint(Canvas canvas, Rect box) {
    if (box.isEmpty) return;
    final shape = RRect.fromRectAndRadius(box, Radius.circular(box.shortestSide / 2));
    if (shadows.isNotEmpty || hairline != null) {
      paintGlassShadow(canvas, shape, shadows: shadows, hairline: hairline);
    }
    canvas.drawRRect(
      shape,
      Paint()
        ..shader = ui.Gradient.linear(
          box.topCenter,
          Offset(box.center.dx, box.top + box.height * gradientEnd),
          [top, bottom],
        ),
    );
    if (ring case final ring?) _stroke(canvas, shape, ringWidth, Paint()..color = ring);
    if (topLight.a == 0 && edgeLight.a == 0) return;
    if (hasGlow) _paintGlow(canvas, shape);
    _stroke(
      canvas,
      shape,
      1,
      Paint()
        ..shader = ui.Gradient.linear(
          box.topCenter,
          box.bottomCenter,
          [topLight, edgeLight, edgeLight.withValues(alpha: 0), edgeLight],
          const [0, 0.26, 0.5, 0.88],
        ),
    );
  }

  static const double _glowWidth = 5;
  static const double _glowBlur = 4;

  void _paintGlow(Canvas canvas, RRect shape) {
    canvas
      ..save()
      ..clipRRect(shape)
      ..drawRRect(
        shape.deflate(0.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = _glowWidth
          ..color = edgeLight
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, _glowBlur),
      )
      ..restore();
  }

  static void _stroke(Canvas canvas, RRect shape, double width, Paint paint) => canvas.drawRRect(
    shape.deflate(width / 2),
    paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = width,
  );
}
