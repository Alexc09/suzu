/// How a sound mix is named (spec §6.13 "Mix name", tonal-mixes.js `shortName`, `names`):
/// short names from its example song titles, never words that are not in a title.
library;

/// A short name longer than this is cut at a word and gets "…".
const int maxShortNameLength = 24;

/// How many example names a mix title uses.
const int namesPerMix = 2;

const String _ellipsis = '…';

/// A name needs at least one letter or digit: a title of only spaces, marks or invisible
/// characters gives no name.
final _visible = RegExp(r'[\p{L}\p{N}]', unicode: true);

final _leadingTrackNumber = RegExp(r'^(\d+[\s._-]+)+');
final _quoted = RegExp(r'''^["“”'‘’「『]([^"“”'‘’」』]+)["“”'‘’」』]''');

/// Text separators that end the name part of a title ("Mira Vale - Late Bloom" → "Mira Vale").
const _separators = [
  ' - ',
  ' – ',
  ' — ',
  ' _ ',
  ' | ',
  ': ',
  '：',
  ', ',
  '~',
  '～',
  '/',
  '⧸',
  '#',
];
const _openingBrackets = ['(', '[', '【', '「', '『'];

/// ". " ends the name only after a word of 4 or more letters ("Holst. Suite" → "Holst",
/// but "No. 1" stays).
final _sentenceStop = RegExp(r'\p{L}{4,}\. ', unicode: true);

/// A short name for one example song and whether it had to be shortened with "…".
({String name, bool wasCut}) shortMixName(String title) {
  var name = title.trim().replaceFirst(_leadingTrackNumber, '');
  final quoted = _quoted.firstMatch(name);
  final quotedName = quoted?.group(1)!.trim() ?? '';
  if (quotedName.isNotEmpty) return _limited(quotedName);
  var cutAt = name.length;
  for (final separator in [..._separators, ..._openingBrackets]) {
    final at = name.indexOf(separator);
    if (at > 0 && at < cutAt) cutAt = at;
  }
  final stop = _sentenceStop.firstMatch(name);
  if (stop != null && stop.end - 2 < cutAt) cutAt = stop.end - 2;
  name = name.substring(0, cutAt).trim();
  return _limited(name.isEmpty ? title.trim() : name);
}

({String name, bool wasCut}) _limited(String name) {
  if (name.length <= maxShortNameLength) return (name: name, wasCut: false);
  final lastSpace = name.lastIndexOf(' ', maxShortNameLength);
  final cut = lastSpace > 0
      ? name.substring(0, lastSpace)
      : name.substring(0, maxShortNameLength - 1);
  return (name: '${cut.trimRight()}$_ellipsis', wasCut: true);
}

/// Up to [namesPerMix] names from [exampleTitles], preferring names that were not cut, with no
/// duplicates, in example order.
List<String> mixExampleNames(List<String> exampleTitles) {
  final shortNames = [for (final title in exampleTitles) shortMixName(title)];
  final pickedIndexes = <int>{};
  final seen = <String>{};
  for (final wantsUncut in [true, false]) {
    for (var i = 0; i < shortNames.length; i++) {
      final short = shortNames[i];
      if (pickedIndexes.length == namesPerMix) break;
      final isNameless = !_visible.hasMatch(short.name);
      if (short.wasCut == wantsUncut || isNameless) continue;
      if (seen.add(short.name.toLowerCase())) pickedIndexes.add(i);
    }
  }
  return [
    for (var i = 0; i < shortNames.length; i++)
      if (pickedIndexes.contains(i)) shortNames[i].name,
  ];
}
