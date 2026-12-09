import 'dart:math';

import 'package:flutter/material.dart';

import '../../../data/chords/chord_quality.dart';
import '../../../data/chords/chord_shapes.dart';
import 'chord_colors.dart';
import 'chord_shape_view.dart';
import 'shape_canvas.dart';

/// Four frets of a neck with the fingers on it (`fretSVG` in tonal-chord-shapes.js, whose units these
/// are). Left-handed turns it around; the numbers stay readable.
class NeckPainter extends CustomPainter {
  NeckPainter({
    required this.chord,
    required this.instrument,
    required this.isLeftHanded,
    required this.size,
    this.drawnScale = 1,
    required this.colors,
  }) : _shape = fretShape(chord, instrument);

  final PlayedChord chord;
  final ChordInstrument instrument;
  final bool isLeftHanded;
  final ChordShapeSize size;
  final double drawnScale;
  final NeckColors colors;
  final FretShape _shape;

  static const int _rows = 4;
  static const double _fretHeight = 34;
  static const double _top = 28;
  static const double _bottom = 4;
  static const double _side = 42;

  /// A tight drawing has the fret number's side and a narrow one, always the same width together, so
  /// that shapes side by side are equally large.
  static const double _tightNumberSide = 38;
  static const double _tightOtherSide = 14;
  static const double _tightNumberInset = 12;
  static const double _dotRadius = 13;
  static const double _openRadius = 6;
  static const double _openRise = 15;
  static const double _muteRise = 9;
  static const double _muteSize = 21;
  static const double _lineWidth = 2;
  static const double _fretWidth = 1.5;
  static const double _thickestString = 2.6;
  static const double _thinnestString = 1.2;
  static const double _fretNumberDrop = 6;

  bool get _isTight => size == ChordShapeSize.tight;
  double get _digitSize => _isTight ? 21 : 17;
  double get _digitDrop => _isTight ? 7.5 : 6;
  double get _fretNumberSize => switch (size) {
    ChordShapeSize.large => 20,
    ChordShapeSize.small => 30,
    ChordShapeSize.tight => 19,
  };

  @override
  void paint(Canvas canvas, Size box) {
    if (box.isEmpty) return;
    final stringCount = _shape.frets.length;
    final gap = stringCount == 6 ? 30.0 : 36.0;
    final neckWidth = gap * (stringCount - 1);
    final highest = _shape.frets.whereType<int>().fold(0, max);
    final firstFret = highest <= _rows ? 1 : _shape.lowestPressedFret;
    final width = neckWidth + (_isTight ? _tightNumberSide + _tightOtherSide : 2 * _side);
    final start = !_isTight || firstFret == 1
        ? (width - neckWidth) / 2
        : isLeftHanded
        ? _tightOtherSide
        : _tightNumberSide;
    final scale = fitDrawing(canvas, box, Size(width, _top + _rows * _fretHeight + _bottom));
    final hasDigits =
        size != ChordShapeSize.small && _digitSize * scale * drawnScale >= smallestShapeDigit;

    double xOf(int string) => start + gap * (isLeftHanded ? stringCount - 1 - string : string);
    double yOf(int fret) => _top + (fret - firstFret + 0.5) * _fretHeight;

    _paintNeck(canvas, start: start, neckWidth: neckWidth, xOf: xOf);
    if (firstFret == 1) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(start - 2, _top - 5, neckWidth + 4, 6),
          const Radius.circular(2),
        ),
        Paint()..color = colors.nut,
      );
    } else {
      final inset = _isTight ? _tightNumberInset : _side / 3;
      drawShapeText(
        canvas,
        '$firstFret',
        x: isLeftHanded ? width - inset : inset,
        baseline: yOf(firstFret) + _fretNumberDrop,
        size: _fretNumberSize,
        color: colors.nut,
      );
    }

    void digit(int finger, double x, int fret, Color color) {
      if (!hasDigits) return;
      drawShapeText(
        canvas,
        '$finger',
        x: x,
        baseline: yOf(fret) + _digitDrop,
        size: _digitSize,
        color: color,
      );
    }

    final barres = _shape.barres;
    for (final barre in barres) {
      final left = min(xOf(barre.from), xOf(barre.to));
      final right = max(xOf(barre.from), xOf(barre.to));
      canvas.drawRRect(
        RRect.fromLTRBR(
          left - _dotRadius,
          yOf(barre.fret) - _dotRadius,
          right + _dotRadius,
          yOf(barre.fret) + _dotRadius,
          const Radius.circular(_dotRadius),
        ),
        Paint()..color = colors.dot,
      );
      digit(barre.finger, (left + right) / 2, barre.fret, colors.digit);
    }
    for (final (string, fret) in _shape.frets.indexed) {
      final finger = _shape.fingers[string];
      final x = xOf(string);
      if (fret == null) {
        if (instrument != ChordInstrument.bass) {
          drawShapeText(
            canvas,
            '×',
            x: x,
            baseline: _top - _muteRise,
            size: _muteSize,
            color: colors.pale,
          );
        }
      } else if (fret == 0) {
        _paintOpen(canvas, Offset(x, _top - _openRise), isMain: _shape.mainString == string);
      } else if (!barres.any((barre) => barre.finger == finger)) {
        final isSoft = _shape.mainString != null && _shape.mainString != string;
        _paintDot(canvas, Offset(x, yOf(fret)), isSoft: isSoft);
        digit(finger, x, fret, isSoft ? colors.softDigit : colors.digit);
      }
    }
  }

  void _paintNeck(
    Canvas canvas, {
    required double start,
    required double neckWidth,
    required double Function(int string) xOf,
  }) {
    final fret = Paint()
      ..color = colors.fret
      ..strokeWidth = _fretWidth;
    for (var row = 0; row <= _rows; row++) {
      final y = _top + row * _fretHeight;
      canvas.drawLine(Offset(start, y), Offset(start + neckWidth, y), fret);
    }
    final lastString = _shape.frets.length - 1;
    for (var string = 0; string <= lastString; string++) {
      canvas.drawLine(
        Offset(xOf(string), _top),
        Offset(xOf(string), _top + _rows * _fretHeight),
        Paint()
          ..color = colors.string
          ..strokeWidth =
              _thickestString - string * (_thickestString - _thinnestString) / lastString,
      );
    }
  }

  void _paintOpen(Canvas canvas, Offset center, {required bool isMain}) {
    if (isMain) canvas.drawCircle(center, _openRadius, Paint()..color = colors.mainOpen);
    canvas.drawCircle(
      center,
      _openRadius,
      Paint()
        ..color = isMain ? colors.mainOpen : colors.pale
        ..style = PaintingStyle.stroke
        ..strokeWidth = _lineWidth,
    );
  }

  void _paintDot(Canvas canvas, Offset center, {required bool isSoft}) {
    canvas.drawCircle(center, _dotRadius, Paint()..color = isSoft ? colors.softDot : colors.dot);
    if (!isSoft) return;
    canvas.drawCircle(
      center,
      _dotRadius,
      Paint()
        ..color = colors.softOutline
        ..style = PaintingStyle.stroke
        ..strokeWidth = _lineWidth,
    );
  }

  @override
  bool shouldRepaint(NeckPainter oldDelegate) =>
      oldDelegate.chord != chord ||
      oldDelegate.instrument != instrument ||
      oldDelegate.isLeftHanded != isLeftHanded ||
      oldDelegate.size != size ||
      oldDelegate.drawnScale != drawnScale ||
      oldDelegate.colors != colors;
}
