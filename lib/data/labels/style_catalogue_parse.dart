import 'dart:convert';

import '../logic/labels.dart' show styleGroupSeparator;

/// Where the list of the AI's style labels lives (README next to it).
const String styleCatalogueAssetPath = 'assets/labels/discogs400_styles.json';

/// The style labels read from the file, and what was wrong with it.
class StyleCatalogueParse {
  const StyleCatalogueParse(this.styles, this.problems);

  final List<String> styles;
  final List<String> problems;
}

/// Reads `{"styles": ["Genre---Style", …]}`. Bad entries (not text, no "---" between a
/// non-empty group and name, repeats) are skipped and listed in [StyleCatalogueParse.problems];
/// a file that is not that shape gives no styles.
StyleCatalogueParse parseStyleCatalogue(String jsonText) {
  final Object? decoded;
  try {
    decoded = jsonDecode(jsonText);
  } on FormatException catch (e) {
    return StyleCatalogueParse(const [], ['not valid JSON: ${e.message}']);
  }
  final entries = decoded is Map<String, Object?> ? decoded['styles'] : null;
  if (entries is! List<Object?>) {
    return const StyleCatalogueParse([], [
      'expected an object with a "styles" list',
    ]);
  }
  final styles = <String>[];
  final seen = <String>{};
  final problems = <String>[];
  for (final (index, entry) in entries.indexed) {
    if (entry is! String || !_isGroupAndName(entry)) {
      problems.add('styles[$index] is not "Group---Style": $entry');
    } else if (!seen.add(entry)) {
      problems.add('styles[$index] repeats "$entry"');
    } else {
      styles.add(entry);
    }
  }
  return StyleCatalogueParse(List.unmodifiable(styles), problems);
}

bool _isGroupAndName(String label) {
  final parts = label.split(styleGroupSeparator);
  return parts.length == 2 && parts.every((part) => part.trim().isNotEmpty);
}
