import 'package:flutter/material.dart';

import '../../../data/chords/chord_names.dart';
import '../../../data/chords/chord_quality.dart';
import '../../../data/chords/chord_shapes.dart';
import 'chord_colors.dart';
import 'neck_painter.dart';
import 'piano_painter.dart';

/// How a shape is drawn.
enum ChordShapeSize {
  /// The chord playing now.
  large,

  /// The next chord: paler, without numbers.
  small,

  /// Less room beside the neck and larger numbers (the sheet's tiles; the style Cards).
  tight,
}

/// Where the fingers go for [chord], as large as its place allows.
class ChordShapeView extends StatelessWidget {
  const ChordShapeView({
    super.key,
    required this.chord,
    required this.chordKey,
    required this.instrument,
    this.isLeftHanded = false,
    this.size = ChordShapeSize.large,
    this.isOnAccent = false,
  });

  final PlayedChord chord;

  /// Decides between sharps and flats on the piano's keys.
  final ChordKey chordKey;
  final ChordInstrument instrument;
  final bool isLeftHanded;
  final ChordShapeSize size;

  /// On a tile filled with the main colour.
  final bool isOnAccent;

  @override
  Widget build(BuildContext context) {
    final colors = ChordColors.of(context);
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.infinite,
        painter: instrument == ChordInstrument.piano
            ? PianoPainter(chord: chord, chordKey: chordKey, colors: colors.keys, size: size)
            : NeckPainter(
                chord: chord,
                instrument: instrument,
                isLeftHanded: isLeftHanded,
                size: size,
                colors: isOnAccent
                    ? colors.neckOnAccent
                    : colors.neck(isSmall: size == ChordShapeSize.small),
              ),
      ),
    );
  }
}
