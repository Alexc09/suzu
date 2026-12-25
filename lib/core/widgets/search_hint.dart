import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'whole_words.dart';

/// The hint of a search field, whole on one line: smaller when it is wider than the field. A field
/// of two lines would jump back to one at the first letter typed.
class SearchHint extends StatelessWidget {
  const SearchHint(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => WholeWords.oneLine(
    child: Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.bodyLarge?.copyWith(color: context.colors.onSurfaceVariant),
    ),
  );
}
