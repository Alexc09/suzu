/// Accented Latin letters and the plain letters they search as. Each
/// character in [_accented] maps to the string at the same index of
/// [_plain] ('ß' and 'æ' fold to two letters, so they are handled apart).
const String _accented =
    'àáâãäåāăąçćĉċčďđèéêëēĕėęěĝğġģĥħìíîïĩīĭįıĵķĺļľ'
    'ŀłñńņňòóôõöøōŏőŕŗřśŝşšţťŧùúûüũūŭůűųŵýÿŷźżž';
const String _plain =
    'aaaaaaaaacccccddeeeeeeeeegggghhiiiiiiiiijklll'
    'llnnnnooooooooorrrsssstttuuuuuuuuuuwyyyzzz';
const Map<String, String> _multiLetterFolds = {
  'ß': 'ss',
  'æ': 'ae',
  'œ': 'oe',
  'þ': 'th',
};

final Map<int, String> _foldByRune = () {
  assert(_accented.length == _plain.length,
      'Every accented letter needs one plain letter.');
  return {
    for (var i = 0; i < _accented.length; i++)
      _accented.codeUnitAt(i): _plain[i],
    for (final entry in _multiLetterFolds.entries)
      entry.key.codeUnitAt(0): entry.value,
  };
}();

/// Lower-cases [text] and strips accents from Latin letters, so "Kayōkyoku"
/// and "kayokyoku" match. Other scripts (Japanese, Korean …) pass through.
String foldForSearch(String text) {
  final lower = text.toLowerCase();
  final buffer = StringBuffer();
  for (final rune in lower.runes) {
    buffer.write(_foldByRune[rune] ?? String.fromCharCode(rune));
  }
  return buffer.toString();
}

/// The plain letters an accented Latin letter (already lower case) searches as, or null when it
/// has none. Used by the Search tab's folding (`search_fold.dart`).
String? latinFoldOf(int rune) => _foldByRune[rune];
