import 'package:flutter/material.dart';

import '../../../data/chords/chord_names.dart';
import '../../../data/chords/chord_quality.dart';
import '../../../data/chords/chord_shapes.dart';
import 'chord_colors.dart';
import 'chord_shape_view.dart';
import 'shape_canvas.dart';

/// Two octaves from C with the keys to press, their fingers and their notes (`pianoSVG` in
/// tonal-chord-shapes.js, whose units these are).
class PianoPainter extends CustomPainter {
  PianoPainter({
    required this.chord,
    required this.chordKey,
    required this.colors,
    required this.size,
    this.drawnScale = 1,
  }) : _shape = pianoShape(chord);

  final PlayedChord chord;
  final ChordKey chordKey;
  final KeyColors colors;
  final ChordShapeSize size;
  final double drawnScale;
  final PianoShape _shape;

  static const List<int> _whiteNotes = [0, 2, 4, 5, 7, 9, 11];

  /// A black key's note, and how many white keys of its octave are left of its middle.
  static const Map<int, int> _whitesBefore = {1: 1, 3: 2, 6: 4, 8: 5, 10: 6};
  static const String _leftHand = 'L';
  static const double _whiteWidth = 24;
  static const double _whiteHeight = 108;
  static const double _blackWidth = 18;
  static const double _blackHeight = 66;
  static const double _keyRadius = 4;

  /// From the end of the key up to the middle of the finger's dot; the note's name is below it.
  static const double _fingerRise = 31;
  static const double _noteRise = 7;
  static const double _whiteNoteSize = 14;
  static const double _blackNoteSize = 11;

  bool get _isTight => size == ChordShapeSize.tight;
  double get _fingerRadius => _isTight ? 11.5 : 10;
  double get _fingerSize => _isTight ? 21 : 15;
  double get _fingerDrop => _isTight ? 7.5 : 5.5;

  @override
  void paint(Canvas canvas, Size box) {
    if (box.isEmpty) return;
    const octaves = pianoKeyCount ~/ semitonesInOctave;
    final scale = fitDrawing(
      canvas,
      box,
      Size(octaves * _whiteNotes.length * _whiteWidth + 2, _whiteHeight + 2),
    );
    for (final isBlack in [false, true]) {
      for (var key = 0; key < pianoKeyCount; key++) {
        if (_whitesBefore.containsKey(key % semitonesInOctave) == isBlack) {
          _paintKey(canvas, key, isBlack: isBlack, scale: scale);
        }
      }
    }
  }

  void _paintKey(Canvas canvas, int key, {required bool isBlack, required double scale}) {
    final note = key % semitonesInOctave;
    final whitesInOctaves = key ~/ semitonesInOctave * _whiteNotes.length;
    final left = isBlack
        ? (whitesInOctaves + _whitesBefore[note]!) * _whiteWidth - _blackWidth / 2
        : (whitesInOctaves + _whiteNotes.indexOf(note)) * _whiteWidth;
    final width = isBlack ? _blackWidth : _whiteWidth;
    final height = isBlack ? _blackHeight : _whiteHeight;
    final pressed = _shape.keys.indexOf(key);
    final isLeftHand = key == _shape.leftHandKey;
    final isPressed = pressed >= 0 || isLeftHand;
    final isRoot = isPressed && note == chord.root;
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(left + 1, 1, isBlack ? width : width - 1, height),
      const Radius.circular(_keyRadius),
    );
    final fill = isRoot
        ? colors.root
        : isPressed
        ? colors.note
        : isBlack
        ? colors.black
        : colors.white;
    canvas
      ..drawRRect(rect, Paint()..color = fill)
      ..drawRRect(
        rect,
        Paint()
          ..color = isBlack ? colors.white : colors.whiteOutline
          ..style = PaintingStyle.stroke,
      );
    final isReadable = _fingerSize * scale * drawnScale >= smallestShapeDigit;
    if (!isPressed || size == ChordShapeSize.small || !isReadable) return;

    final x = left + 1 + width / 2;
    final ink = isRoot ? colors.rootInk : colors.noteInk;
    final fingerY = height - _fingerRise;
    canvas.drawCircle(Offset(x, fingerY), _fingerRadius, Paint()..color = ink);
    drawShapeText(
      canvas,
      isLeftHand ? _leftHand : '${_shape.fingers[pressed]}',
      x: x,
      baseline: fingerY + _fingerDrop,
      size: _fingerSize,
      color: fill,
    );
    if (!_isTight) {
      drawNoteName(
        canvas,
        chordKey.noteName(note),
        x: x,
        baseline: height - _noteRise,
        size: isBlack ? _blackNoteSize : _whiteNoteSize,
        color: ink,
      );
    }
  }

  @override
  bool shouldRepaint(PianoPainter oldDelegate) =>
      oldDelegate.chord != chord ||
      oldDelegate.chordKey.usesFlats != chordKey.usesFlats ||
      oldDelegate.colors != colors ||
      oldDelegate.size != size ||
      oldDelegate.drawnScale != drawnScale;
}
