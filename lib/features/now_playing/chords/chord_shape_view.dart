import 'package:flutter/material.dart';

import '../../../core/theme/app_motion.dart';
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
    this.isPale = false,
    this.drawnScale = 1,
  });

  final PlayedChord chord;

  /// Decides between sharps and flats on the piano's keys.
  final ChordKey chordKey;
  final ChordInstrument instrument;
  final bool isLeftHanded;
  final ChordShapeSize size;

  /// On a tile filled with the main colour.
  final bool isOnAccent;

  /// A chord that is not playing now, with its numbers.
  final bool isPale;

  /// The shape is laid out at its full size and then drawn at this share of it. Decides whether its
  /// numbers can be read.
  final double drawnScale;

  @override
  Widget build(BuildContext context) {
    final colors = ChordColors.of(context);
    if (instrument == ChordInstrument.piano) {
      return ExcludeSemantics(
        child: _ChangingKeys(
          chord: chord,
          chordKey: chordKey,
          colors: colors.keys,
          size: size,
          drawnScale: drawnScale,
        ),
      );
    }
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.infinite,
        painter: NeckPainter(
          chord: chord,
          instrument: instrument,
          isLeftHanded: isLeftHanded,
          size: size,
          drawnScale: drawnScale,
          colors: isOnAccent
              ? colors.neckOnAccent
              : colors.neck(isPale: isPale || size == ChordShapeSize.small),
        ),
      ),
    );
  }
}

/// The keyboard stays; at a new chord only the keys change (tonal-chords.js `putShape`). With Remove
/// animations at once.
class _ChangingKeys extends StatefulWidget {
  const _ChangingKeys({
    required this.chord,
    required this.chordKey,
    required this.colors,
    required this.size,
    required this.drawnScale,
  });

  final PlayedChord chord;
  final ChordKey chordKey;
  final KeyColors colors;
  final ChordShapeSize size;
  final double drawnScale;

  @override
  State<_ChangingKeys> createState() => _ChangingKeysState();
}

class _ChangingKeysState extends State<_ChangingKeys> with SingleTickerProviderStateMixin {
  late final AnimationController _change = AnimationController(
    vsync: this,
    duration: AppMotion.pianoKeys,
    value: 1,
  );
  PlayedChord? _before;

  @override
  void didUpdateWidget(_ChangingKeys oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.chord == widget.chord) return;
    if (AppMotion.isReduced(context)) {
      _change.value = 1;
    } else {
      _before = oldWidget.chord;
      _change.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _change.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _change,
    builder: (context, _) => CustomPaint(
      size: Size.infinite,
      painter: PianoPainter(
        chord: widget.chord,
        chordKey: widget.chordKey,
        colors: widget.colors,
        size: widget.size,
        drawnScale: widget.drawnScale,
        before: _change.value < 1 ? _before : null,
        change: Curves.easeOut.transform(_change.value),
      ),
    ),
  );
}
