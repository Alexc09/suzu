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
    this.before,
    this.change = 1,
  }) : _shape = pianoShape(chord),
       _beforeShape = before == null || change >= 1 ? null : pianoShape(before);

  final PlayedChord chord;
  final ChordKey chordKey;
  final KeyColors colors;
  final ChordShapeSize size;
  final double drawnScale;

  /// The chord shown before a change, while [change] goes from 0 to 1: the keys' colours go over,
  /// its fingers and notes fade out while the new ones fade in.
  final PlayedChord? before;
  final double change;
  final PianoShape _shape;
  final PianoShape? _beforeShape;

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
    final drawing = Size(octaves * _whiteNotes.length * _whiteWidth + 2, _whiteHeight + 2);
    final scale = fitDrawing(canvas, box, drawing);
    for (final isBlack in [false, true]) {
      for (var key = 0; key < pianoKeyCount; key++) {
        if (_whitesBefore.containsKey(key % semitonesInOctave) == isBlack) {
          _paintKey(canvas, key, isBlack: isBlack);
        }
      }
    }
    final isReadable = _fingerSize * scale * drawnScale >= smallestShapeDigit;
    if (size == ChordShapeSize.small || !isReadable) return;
    // The marks of white keys are below the black keys, so they can all be drawn last.
    final beforeShape = _beforeShape;
    if (beforeShape == null) {
      _paintMarks(canvas, _shape, chord);
      return;
    }
    for (final (shape, played, opacity) in [
      (beforeShape, before!, 1 - change),
      (_shape, chord, change),
    ]) {
      canvas.saveLayer(Offset.zero & drawing, Paint()..color = Color.fromRGBO(0, 0, 0, opacity));
      _paintMarks(canvas, shape, played);
      canvas.restore();
    }
  }

  static bool _isBlack(int key) => _whitesBefore.containsKey(key % semitonesInOctave);

  static double _leftOf(int key) {
    final note = key % semitonesInOctave;
    final whitesInOctaves = key ~/ semitonesInOctave * _whiteNotes.length;
    return _isBlack(key)
        ? (whitesInOctaves + _whitesBefore[note]!) * _whiteWidth - _blackWidth / 2
        : (whitesInOctaves + _whiteNotes.indexOf(note)) * _whiteWidth;
  }

  Color _fillOf(int key, PianoShape shape, PlayedChord played) {
    final isPressed = shape.keys.contains(key) || key == shape.leftHandKey;
    if (isPressed && key % semitonesInOctave == played.root) return colors.root;
    if (isPressed) return colors.note;
    return _isBlack(key) ? colors.black : colors.white;
  }

  void _paintKey(Canvas canvas, int key, {required bool isBlack}) {
    final left = _leftOf(key);
    final width = isBlack ? _blackWidth : _whiteWidth;
    final height = isBlack ? _blackHeight : _whiteHeight;
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(left + 1, 1, isBlack ? width : width - 1, height),
      const Radius.circular(_keyRadius),
    );
    final now = _fillOf(key, _shape, chord);
    final beforeShape = _beforeShape;
    final fill = beforeShape == null
        ? now
        : Color.lerp(_fillOf(key, beforeShape, before!), now, change)!;
    canvas
      ..drawRRect(rect, Paint()..color = fill)
      ..drawRRect(
        rect,
        Paint()
          ..color = isBlack ? colors.white : colors.whiteOutline
          ..style = PaintingStyle.stroke,
      );
  }

  /// The fingers' dots and numbers, and the notes' names, of [shape].
  void _paintMarks(Canvas canvas, PianoShape shape, PlayedChord played) {
    for (final key in {...shape.keys, ?shape.leftHandKey}) {
      final note = key % semitonesInOctave;
      final isBlack = _isBlack(key);
      final height = isBlack ? _blackHeight : _whiteHeight;
      final isRoot = note == played.root;
      final fill = isRoot ? colors.root : colors.note;
      final x = _leftOf(key) + 1 + (isBlack ? _blackWidth : _whiteWidth) / 2;
      final ink = isRoot ? colors.rootInk : colors.noteInk;
      final fingerY = height - _fingerRise;
      final pressed = shape.keys.indexOf(key);
      canvas.drawCircle(Offset(x, fingerY), _fingerRadius, Paint()..color = ink);
      drawShapeText(
        canvas,
        key == shape.leftHandKey ? _leftHand : '${shape.fingers[pressed]}',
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
  }

  @override
  bool shouldRepaint(PianoPainter oldDelegate) =>
      oldDelegate.chord != chord ||
      oldDelegate.before != before ||
      oldDelegate.change != change ||
      oldDelegate.chordKey.usesFlats != chordKey.usesFlats ||
      oldDelegate.colors != colors ||
      oldDelegate.size != size ||
      oldDelegate.drawnScale != drawnScale;
}
