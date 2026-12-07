import 'package:flutter/material.dart';

import 'glass_engine.dart';
import 'glass_paint.dart';
import 'glass_values.dart';

/// What lies under a switch's or slider's drop: one rounded bar, part of it in a second colour.
@immutable
class GlassBar {
  const GlassBar({
    required this.box,
    required this.color,
    this.fillFrom = 0,
    this.fillTo = 0,
    this.fillColor = const Color(0x00000000),
  });

  final Rect box;
  final Color color;

  /// The part in [fillColor], along x, in the same coordinates as [box].
  final double fillFrom;
  final double fillTo;
  final Color fillColor;

  /// Draws the bar, leaving out what [lenses] draw themselves.
  void paint(Canvas canvas, {List<Rect> lenses = const []}) {
    canvas.save();
    for (final lens in lenses) {
      final hole = RRect.fromRectAndRadius(lens, Radius.circular(lens.shortestSide / 2));
      canvas.clipPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(box.expandToInclude(lens).inflate(1))
          ..addRRect(hole),
      );
    }
    final shape = RRect.fromRectAndRadius(box, Radius.circular(box.shortestSide / 2));
    canvas.drawRRect(shape, Paint()..color = color);
    if (fillTo > fillFrom) {
      canvas
        ..clipRRect(shape)
        ..drawRect(
          Rect.fromLTRB(fillFrom, box.top, fillTo, box.bottom),
          Paint()..color = fillColor,
        );
    }
    canvas.restore();
  }
}

/// Draws the clear drop over [bar]: the bar bent by the glass, then the drop's own [look].
///
/// It needs no picture of the page. The bar is simple enough for the shader to work out, and beside
/// it there is only the plain [surface], which a lens does not change but for its brightness.
void paintGlassLens(
  Canvas canvas, {
  required GlassPrograms programs,
  required GlassBar bar,
  required Rect lens,
  required GlassLensValues values,
  required GlassDropLook look,
  required Color surface,
  required double pixelRatio,
}) {
  final shape = RRect.fromRectAndRadius(lens, Radius.circular(lens.shortestSide / 2));
  const extraLight = GlassLensValues.brightness - 1;
  canvas.drawRRect(
    shape,
    Paint()
      ..blendMode = BlendMode.plus
      ..color = Color.from(
        alpha: 1,
        red: surface.r * extraLight,
        green: surface.g * extraLight,
        blue: surface.b * extraLight,
      ),
  );
  final box = bar.box.shift(-lens.topLeft);
  final shader = programs.lens.fragmentShader();
  var index = 0;
  for (final value in [
    lens.width, lens.height, pixelRatio, //
    values.bezel, values.bend, values.isRidge ? 1.0 : 0.0,
    box.left, box.top, box.right, box.bottom,
    bar.fillFrom - lens.left, bar.fillTo - lens.left,
    ..._premultiplied(bar.color), ..._premultiplied(bar.fillColor),
    GlassLensValues.brightness,
  ]) {
    shader.setFloat(index++, value);
  }
  canvas
    ..save()
    ..translate(lens.left, lens.top)
    ..drawRect((Offset.zero & lens.size).inflate(1 / pixelRatio), Paint()..shader = shader)
    ..restore();
  shader.dispose();
  look.paint(canvas, lens);
}

List<double> _premultiplied(Color color) => [
  color.r * color.a,
  color.g * color.a,
  color.b * color.a,
  color.a,
];
