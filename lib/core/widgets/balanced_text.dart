import 'package:flutter/material.dart';

/// Text whose lines are about equally long (CSS `text-wrap: balance`): as narrow as it can be
/// without needing one more line.
class BalancedText extends StatelessWidget {
  const BalancedText(this.text, {super.key, required this.style});

  final String text;
  final TextStyle style;

  static const double _precision = 1;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: DefaultTextStyle.of(context).style.merge(style)),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout(maxWidth: constraints.maxWidth);
      final height = painter.height;
      var tooNarrow = 0.0;
      var wideEnough = constraints.maxWidth;
      while (wideEnough - tooNarrow > _precision) {
        final width = (tooNarrow + wideEnough) / 2;
        painter.layout(maxWidth: width);
        final fits = painter.height <= height && painter.minIntrinsicWidth <= width;
        fits ? wideEnough = width : tooNarrow = width;
      }
      painter.dispose();
      return Align(
        alignment: AlignmentDirectional.centerStart,
        heightFactor: 1,
        child: SizedBox(
          width: wideEnough,
          child: Text(text, style: style),
        ),
      );
    },
  );
}
