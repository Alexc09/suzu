import 'package:flutter/material.dart';

import '../theme/app_dimensions.dart';

/// Words with a button after them on one line, or below them when the button takes too much of the
/// line (large text, a long word for Undo): the words never shrink to nothing.
class WordsAndButton extends StatelessWidget {
  const WordsAndButton({
    super.key,
    required this.words,
    required this.button,
    required this.buttonWidth,
  });

  final Widget words;
  final Widget button;

  /// The width [button] takes ([textWidthIn] and its padding).
  final double buttonWidth;

  static const double _gap = 8;

  /// A button wider than this share of the line goes on a line of its own.
  static const double _widestButtonShare = 0.4;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (buttonWidth <= constraints.maxWidth * _widestButtonShare) {
        return Row(
          children: [
            Expanded(child: words),
            const SizedBox(width: _gap),
            button,
          ],
        );
      }
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(top: AppSpacing.sm, end: _gap),
            child: words,
          ),
          Align(alignment: AlignmentDirectional.centerEnd, child: button),
        ],
      );
    },
  );
}

/// The width of [text] on one line in [style], at the text size of [context].
double textWidthIn(BuildContext context, String text, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}
