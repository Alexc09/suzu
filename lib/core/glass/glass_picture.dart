import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

/// A small picture of the page behind the glass, with [levels]: smaller copies of it, which is where
/// the shader gets every strength of blur from. All pieces in one scope read the same one.
class GlassPicture {
  GlassPicture._(this.image, this.levels, this.area);

  /// Takes the picture of [content], a finished scene of the page drawn with [transformFor].
  factory GlassPicture.take(ui.Scene content, Size area, Size texels, ui.FragmentShader shader) {
    final image = content.toImageSync(texels.width.toInt(), texels.height.toInt());
    try {
      return GlassPicture._(image, _drawLevels(image, shader), area);
    } on Object {
      image.dispose();
      rethrow;
    }
  }

  static const int _levelCount = 5;
  static const int _smallestStep = 1 << _levelCount;

  final ui.Image image;

  /// The picture at 1/2, 1/4 … 1/32 of its size in one texture: the half at the left, the others in
  /// a column beside it. glass_pane.frag reads them at the same places. The engine's own mipmaps
  /// can't be used: on Adreno GPUs it lets shaders read only the full-size level.
  final ui.Image levels;

  /// Size of what it shows, dp.
  final Size area;

  Size get texels => Size(image.width.toDouble(), image.height.toDouble());

  /// The picture's size for [area]: whole texels of the smallest level, so every level halves evenly.
  static Size texelsFor(Size area, double texelsPerDp) {
    double whole(double length) =>
        ((length * texelsPerDp / _smallestStep).ceil() * _smallestStep).toDouble();
    return Size(whole(area.width), whole(area.height));
  }

  /// Places a layer tree that starts at the page's top left corner into a picture of [texels].
  static Matrix4 transformFor(Size area, Size texels) =>
      Matrix4.diagonal3Values(texels.width / area.width, texels.height / area.height, 1);

  static ui.Image _drawLevels(ui.Image picture, ui.FragmentShader shader) {
    final width = picture.width.toDouble();
    final height = picture.height.toDouble();
    shader.setImageSampler(0, picture, filterQuality: ui.FilterQuality.low);
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    for (var level = 1; level <= _levelCount; level++) {
      final step = 1 << level;
      final origin = level == 1 ? Offset.zero : Offset(width / 2, height * (0.5 - 2 / step));
      shader
        ..setFloat(0, origin.dx)
        ..setFloat(1, origin.dy)
        ..setFloat(2, step.toDouble())
        ..setFloat(3, width)
        ..setFloat(4, height);
      canvas.drawRect(origin & Size(width / step, height / step), Paint()..shader = shader);
    }
    final drawing = recorder.endRecording();
    try {
      return drawing.toImageSync((width * 0.75).round(), (height * 0.5).round());
    } finally {
      drawing.dispose();
    }
  }

  @visibleForTesting
  bool get isDisposed => image.debugDisposed && levels.debugDisposed;

  void dispose() {
    image.dispose();
    levels.dispose();
  }
}
