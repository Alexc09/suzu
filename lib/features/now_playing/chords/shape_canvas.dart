import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/chord_sign.dart';

/// Numbers smaller than this on the screen can't be read, so they are left out.
const double smallestShapeDigit = 9;

/// Makes a drawing of [drawing] units fill [box] as far as it goes, in the middle. Returns the scale.
double fitDrawing(Canvas canvas, Size box, Size drawing) {
  final scale = min(box.width / drawing.width, box.height / drawing.height);
  canvas
    ..translate((box.width - drawing.width * scale) / 2, (box.height - drawing.height * scale) / 2)
    ..scale(scale);
  return scale;
}

/// [text] with its middle at [x] and its foot at [baseline].
void drawShapeText(
  Canvas canvas,
  String text, {
  required double x,
  required double baseline,
  required double size,
  required Color color,
}) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: AppChordsText.inShape(size).copyWith(color: color),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  painter
    ..paint(
      canvas,
      Offset(
        x - painter.width / 2,
        baseline - painter.computeDistanceToActualBaseline(TextBaseline.alphabetic),
      ),
    )
    ..dispose();
}

/// A note's name (one letter, with or without a drawn sign) with its middle at [x].
void drawNoteName(
  Canvas canvas,
  String name, {
  required double x,
  required double baseline,
  required double size,
  required Color color,
}) {
  final sign = name.length > 1 ? ChordSign.of(name.substring(1)) : null;
  final signHeight = size * _noteSignHeight;
  final signWidth = sign == null ? 0.0 : signHeight * sign.width / ChordSign.height;
  drawShapeText(
    canvas,
    name.substring(0, 1),
    x: x - signWidth / 2,
    baseline: baseline,
    size: size,
    color: color,
  );
  if (sign == null) return;
  canvas
    ..save()
    ..translate(x - signWidth / 2 + size * _halfLetter, baseline - signHeight)
    ..scale(signHeight / ChordSign.height)
    ..drawPath(sign.path, Paint()..color = color)
    ..restore();
}

const double _noteSignHeight = 0.76;

/// Half the width of a capital letter, as a share of its size.
const double _halfLetter = 0.34;
