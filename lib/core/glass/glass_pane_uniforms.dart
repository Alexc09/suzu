import 'package:flutter/material.dart';

import 'glass_values.dart';

/// The fade that a piece lies on, in that piece's own dp.
typedef GlassVeilUnder = ({double opacity, double bottom, GlassKind kind});

/// The numbers for glass_pane.frag, in the order of its uniforms.
List<double> glassPaneUniforms({
  required GlassKind kind,
  required GlassTone tone,
  required ColorScheme colors,
  required Color tint,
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
  final isFull = kind.style == GlassStyle.full;
  final light = kind.hasSoftEdge ? GlassLayers.softLight : 1.0;
  return [
    size.width, size.height, radius, pixelRatio, //
    origin.dx, origin.dy, scale.width, scale.height,
    area.width, area.height, texels.width, texels.height,
    kind.style.index.toDouble(), kind.isTopEdgeOnly ? 1 : 0,
    kind.bezel, kind.bend, kind.clearEdge, kind.blur,
    isFull ? GlassLayers.lensBlur : GlassLayers.lightSharpBlur,
    GlassLayers.rimBlur, GlassLayers.rimReach,
    tint.r, tint.g, tint.b, tint.a,
    tone.saturation, tone.contrast, tone.brightness,
    // 0 leaves the rim out.
    tone.lensSaturation, tone.rimSaturation, kind.hasSoftEdge ? 0 : tone.rimBrightness,
    tone.topLight * light, tone.edgeLight * light,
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
