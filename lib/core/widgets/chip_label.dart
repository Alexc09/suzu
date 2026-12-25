import 'package:flutter/material.dart';

import 'whole_words.dart';

/// The label of a Material chip. A chip keeps its label on one line and fades it out at the edge;
/// this one wraps when it is wider than the room, and the chip grows with it.
class ChipLabel extends StatelessWidget {
  const ChipLabel(this.text, {super.key, this.semanticsLabel});

  final String text;
  final String? semanticsLabel;

  /// More than any label needs. Without a number the chip's own single line would count.
  static const int _maxLines = 9;

  @override
  Widget build(BuildContext context) => WholeWords(
    child: Text(text, semanticsLabel: semanticsLabel, softWrap: true, maxLines: _maxLines),
  );
}
