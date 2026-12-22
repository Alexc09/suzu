import 'joined_letters.dart';

/// The common accented Latin letters and the plain letters they search as. Each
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

/// The other accented Latin letters by plain letter: Vietnamese, pinyin, Romanian and rarer ones.
/// [foldCommonAccents] leaves them alone.
const Map<String, String> _rarerAccented = {
  'a': 'ǎǟǡǻȁȃȧḁạảấầẩẫậắằẳẵặ',
  'b': 'ḃḅḇ',
  'c': 'ḉ',
  'd': 'ðḋḍḏḑḓ',
  'e': 'ȅȇȩḕḗḙḛḝẹẻẽếềểễệ',
  'f': 'ḟ',
  'g': 'ǧǵḡ',
  'h': 'ȟḣḥḧḩḫẖ',
  'i': 'ǐȉȋḭḯỉị',
  'j': 'ǰ',
  'k': 'ǩḱḳḵ',
  'l': 'ḷḹḻḽ',
  'm': 'ḿṁṃ',
  'n': 'ǹṅṇṉṋ',
  'o': 'ơǒǫǭȍȏȫȭȯȱṍṏṑṓọỏốồổỗộớờởỡợǿ',
  'p': 'ṕṗ',
  'r': 'ȑȓṙṛṝṟ',
  's': 'șṡṣṥṧṩ',
  't': 'țṫṭṯṱẗ',
  'u': 'ưǔǖǘǚǜȕȗṳṵṷṹṻụủứừửữự',
  'v': 'ṽṿ',
  'w': 'ẁẃẅẇẉẘ',
  'x': 'ẋẍ',
  'y': 'ȳẏẙỳỵỷỹ',
  'z': 'ẑẓẕ',
  'ae': 'ǣǽ',
};

final Map<int, String> _commonFoldByRune = () {
  assert(_accented.length == _plain.length,
      'Every accented letter needs one plain letter.');
  return {
    for (var i = 0; i < _accented.length; i++)
      _accented.codeUnitAt(i): _plain[i],
    for (final entry in _multiLetterFolds.entries)
      entry.key.codeUnitAt(0): entry.value,
  };
}();

final Map<int, String> _foldByRune = {
  ..._commonFoldByRune,
  for (final MapEntry(key: plain, value: letters) in _rarerAccented.entries)
    for (final letter in letters.runes) letter: plain,
};

/// Lower-cases [text] and strips accents from Latin letters, also an accent stored as a sign of
/// its own after the letter (names from a Mac), so "Kayōkyoku" and "kayokyoku" match. Kana and
/// Hangul stored in parts are joined ([joinedLetter]): か and が stay different letters. Other
/// scripts pass through with their signs, which can change the letter.
String foldForSearch(String text) {
  final lower = text.toLowerCase();
  if (_isAscii(lower)) return lower;
  final buffer = StringBuffer();
  var isAfterLatinLetter = false;
  for (var i = 0; i < lower.length;) {
    // Every letter handled here is one code unit; the others pass through unit by unit.
    var unit = lower.codeUnitAt(i++);
    if (isAfterLatinLetter && isCombiningAccent(unit)) continue;
    if (joinedLetter(unit, lower, i) case final joined?) {
      unit = joined.rune;
      i = joined.end;
    }
    final plain = _foldByRune[unit];
    isAfterLatinLetter = plain != null || _isLatinLetter(unit);
    plain == null ? buffer.writeCharCode(unit) : buffer.write(plain);
  }
  return buffer.toString();
}

/// Lower-cases [text] and strips only the common accents. For telling files apart
/// (`file_match_key.dart`): Vietnamese words that differ in one accent ("Bạn", "Bán") are
/// different songs, so their letters stay.
String foldCommonAccents(String text) {
  final buffer = StringBuffer();
  for (final rune in text.toLowerCase().runes) {
    final plain = _commonFoldByRune[rune];
    plain == null ? buffer.writeCharCode(rune) : buffer.write(plain);
  }
  return buffer.toString();
}

/// The plain letters an accented Latin letter (already lower case) searches as, or null when it
/// has none. Used by the Search tab's folding (`search_fold.dart`).
String? latinFoldOf(int rune) => _foldByRune[rune];

/// An accent stored as a sign of its own ("e" + "´"). Not the marks of Japanese, Hindi, Thai,
/// Arabic or Hebrew, which have their own ranges.
bool isCombiningAccent(int rune) => rune >= 0x0300 && rune <= 0x036F;

bool _isAscii(String text) {
  for (var i = 0; i < text.length; i++) {
    if (text.codeUnitAt(i) >= 0x80) return false;
  }
  return true;
}

/// Lower-case Latin letters: ASCII, Latin-1 to IPA, and Latin Extended Additional.
bool _isLatinLetter(int rune) =>
    (rune >= 0x61 && rune <= 0x7A) ||
    (rune >= 0xDF && rune <= 0x02AF && rune != 0xF7) ||
    (rune >= 0x1E00 && rune <= 0x1EFF);
