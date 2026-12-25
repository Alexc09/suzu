import 'package:flutter/material.dart';
import 'package:music_player/core/widgets/whole_words.dart';
import 'package:music_player/core/widgets/words_and_button.dart';

/// A heading with its small count after it on the same line ("More styles  87 styles"), or below it
/// when the two don't fit side by side.
class TitleWithCount extends StatelessWidget {
  const TitleWithCount({
    super.key,
    required this.title,
    required this.titleStyle,
    required this.count,
    required this.countStyle,
    this.gap = 0,
    this.fillsWidth = false,
  });

  final String title;
  final TextStyle titleStyle;
  final String count;
  final TextStyle countStyle;
  final double gap;

  /// The count stands at the end of the line.
  final bool fillsWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final titleText = Semantics(
        header: true,
        child: WholeWords(child: Text(title, style: titleStyle)),
      );
      final countText = Text(count, style: countStyle);
      final width =
          textWidthIn(context, title, titleStyle) + gap + textWidthIn(context, count, countStyle);
      if (width.ceil() > constraints.maxWidth) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [titleText, countText],
        );
      }
      return Row(
        mainAxisSize: fillsWidth ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        spacing: gap,
        children: [
          Flexible(child: titleText),
          countText,
        ],
      );
    },
  );
}
