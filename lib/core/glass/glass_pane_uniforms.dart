import 'package:flutter/material.dart';

import 'glass_values.dart';

/// The fade that a piece lies on, in that piece's own dp.
typedef GlassVeilUnder = ({double opacity, double bottom, GlassKind kind});

/// The numbers for glass_pane.frag, in the order of its uniforms.
List<double> glassPaneUniforms({
  required GlassKind kind,
  required GlassTone tone,
  required ColorScheme colors,
  required Size size,
  required double radius,
  required double pixelRatio,
  required Offset origin,
  required Size scale,
  required Size area,
  required Size texels,
  double veilOpacity = 1,
  GlassVeilUnder? veilUnder,
}) {
  final tint = kind.tintColor(colors);
  final isFull = kind.style == GlassStyle.full;
  return [
    size.width, size.height, radius, pixelRatio, //
    origin.dx, origin.dy, scale.width, scale.height,
    area.width, area.height, texels.width, texels.height,
    kind.style.index.toDouble(), kind.isTopEdgeOnly ? 1 : 0,
    kind.bezel, kind.bend, kind.clearEdge, kind.blur,
    isFull ? GlassLayers.lensBlur : GlassLayers.lightSharpBlur,
    GlassLayers.rimBlur, GlassLayers.rimReach,
    tint.r, tint.g, tint.b, kind.tint,
    tone.saturation, tone.contrast, tone.brightness, tone.rimBrightness,
    tone.topLight, tone.edgeLight,
    // The veil itself only needs its opacity.
    if (kind.style == GlassStyle.veil) ...[
      veilOpacity, 0, 0, 0, //
    ] else ...[
      veilUnder?.opacity ?? 0,
      veilUnder?.bottom ?? 0,
      veilUnder?.kind.blur ?? 0,
      veilUnder?.kind.tint ?? 0,
    ],
    colors.surface.r, colors.surface.g, colors.surface.b,
  ];
}
