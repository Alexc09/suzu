import 'package:flutter/material.dart';

import 'chord_sign.dart';

/// How high a ♯ or ♭ is, as a share of the text's size.
const double chordSignHeight = 0.76;

/// One drawn sign, [height] high.
class ChordSignDrawing extends StatelessWidget {
  const ChordSignDrawing(this.sign, {super.key, required this.height, required this.color});

  final ChordSign sign;
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(height * sign.width / ChordSign.height, height),
    painter: _SignPainter(sign, color),
  );
}

/// [text] with its ♯ and ♭ drawn, because the app's fonts have none. Give the [size] and [color] the
/// text has, and show it without text scaling. The screen reader needs the plain text as a label.
List<InlineSpan> chordTextSpans(
  String text, {
  required double size,
  required Color color,
  double signHeight = chordSignHeight,
  double signRise = 0,
}) => [
  for (final part in ChordSign.partsOf(text))
    if (ChordSign.of(part) case final sign?)
      WidgetSpan(
        alignment: PlaceholderAlignment.aboveBaseline,
        baseline: TextBaseline.alphabetic,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            size * ChordSign.gap,
            0,
            size * ChordSign.gap,
            size * signRise,
          ),
          child: ChordSignDrawing(sign, height: size * signHeight, color: color),
        ),
      )
    else
      TextSpan(text: part),
];

class _SignPainter extends CustomPainter {
  const _SignPainter(this.sign, this.color);

  final ChordSign sign;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas
    ..scale(size.height / ChordSign.height)
    ..drawPath(sign.path, Paint()..color = color);

  @override
  bool shouldRepaint(_SignPainter oldDelegate) =>
      oldDelegate.sign != sign || oldDelegate.color != color;
}
