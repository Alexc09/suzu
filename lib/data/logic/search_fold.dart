import 'joined_letters.dart';
import 'text_fold.dart';

/// Folding for the Search tab (spec §6.6 "Normalising"), close to Unicode NFKC + lower case:
/// - full-width Latin letters and digits become ASCII ("ＡＢＣ" → "abc"); half-width katakana
///   become full-width ("ｶﾞ" → "ガ");
/// - accents are stripped from Latin letters ("é" → "e", also when typed as "e" + a combining
///   accent);
/// - katakana fold to hiragana ("ホタル" → "ほたる") and the long-vowel mark "ー" is dropped, so
///   "ラーメン" and "らめん" match; decomposed kana ("か" + "゙") and Hangul jamo are composed;
/// - apostrophes are dropped ("don't" → "dont"); other punctuation, symbols and spaces become one
///   space between words.
///
/// The original text is kept for display: [FoldedText] maps each folded position back to it, so
/// matched letters can be highlighted.
class FoldedText {
  FoldedText._(this.text, this._starts, this._ends);

  /// Words separated by single spaces, no space at either end.
  final String text;
  final List<int>? _starts;
  final List<int>? _ends;

  /// The `(start, end)` UTF-16 range in the original text covered by folded range [start, end).
  /// Needs `withOffsets: true`.
  (int, int) originalRange(int start, int end) =>
      (_starts![start], _ends![end - 1]);
}

/// Folds [input] as described on [FoldedText]. [withOffsets] keeps the map back to [input].
FoldedText foldForMatching(String input, {bool withOffsets = false}) {
  final folder = _Folder(withOffsets);
  final length = input.length;
  var i = 0;
  while (i < length) {
    final start = i;
    var rune = input.codeUnitAt(i++);
    if (_isHighSurrogate(rune) && i < length) {
      final low = input.codeUnitAt(i);
      if (_isLowSurrogate(low)) {
        rune = 0x10000 + ((rune - 0xD800) << 10) + (low - 0xDC00);
        i++;
      }
    }
    rune = _widthFolded(rune);
    if (joinedLetter(rune, input, i) case final joined?) {
      rune = joined.rune;
      i = joined.end;
    }
    folder.add(rune, start, i);
  }
  return folder.finish();
}

class _Folder {
  _Folder(bool withOffsets)
    : _starts = withOffsets ? <int>[] : null,
      _ends = withOffsets ? <int>[] : null;

  final List<int> _units = [];
  final List<int>? _starts;
  final List<int>? _ends;
  bool _spacePending = false;

  void add(int rune, int start, int end) {
    if (_isDropped(rune)) return;
    if (rune < 0x80) {
      if (rune >= 0x41 && rune <= 0x5A) {
        _emit(rune + 0x20, start, end);
      } else if ((rune >= 0x61 && rune <= 0x7A) ||
          (rune >= 0x30 && rune <= 0x39)) {
        _emit(rune, start, end);
      } else {
        _spacePending = true;
      }
      return;
    }
    if (rune >= katakanaFirst && rune <= katakanaLast) {
      _emit(rune - katakanaToHiragana, start, end);
      return;
    }
    if (_isUncasedLetter(rune)) {
      _emit(rune, start, end);
      return;
    }
    if (!_isWordRune(rune)) {
      _spacePending = true;
      return;
    }
    for (final lower in String.fromCharCode(rune).toLowerCase().runes) {
      if (isCombiningAccent(lower)) continue; // "İ" in lower case is "i" and a dot.
      final latin = latinFoldOf(lower);
      if (latin == null) {
        _emit(lower, start, end);
      } else {
        for (final unit in latin.codeUnits) {
          _emit(unit, start, end);
        }
      }
    }
  }

  void _emit(int rune, int start, int end) {
    if (_spacePending && _units.isNotEmpty) {
      _units.add(0x20);
      _starts?.add(start);
      _ends?.add(start);
    }
    _spacePending = false;
    final units = rune > 0xFFFF
        ? String.fromCharCode(rune).codeUnits
        : <int>[rune];
    for (final unit in units) {
      _units.add(unit);
      _starts?.add(start);
      _ends?.add(end);
    }
  }

  FoldedText finish() =>
      FoldedText._(String.fromCharCodes(_units), _starts, _ends);
}

bool _isHighSurrogate(int unit) => unit >= 0xD800 && unit <= 0xDBFF;
bool _isLowSurrogate(int unit) => unit >= 0xDC00 && unit <= 0xDFFF;

/// Half-width katakana U+FF61–U+FF9D as full-width (NFKC).
const String _halfWidthKana =
    '。「」、・ヲァィゥェォャュョッーアイウエオカキクケコサシスセソタチツテトナニヌネノ'
    'ハヒフヘホマミムメモヤユヨラリルレロワン';

int _widthFolded(int rune) {
  // Full-width ASCII.
  if (rune >= 0xFF01 && rune <= 0xFF5E) return rune - 0xFEE0;
  if (rune == 0x3000) return 0x20; // ideographic space
  if (rune >= 0xFF61 && rune <= 0xFF9D) {
    return _halfWidthKana.codeUnitAt(rune - 0xFF61);
  }
  return rune;
}

/// Dropped without leaving a space: apostrophes, combining accents and kana marks, and the
/// long-vowel mark "ー".
bool _isDropped(int rune) =>
    rune == 0x27 || // '
    rune == 0x2019 || // ’
    rune == 0x02BC || // ʼ
    isCombiningAccent(rune) ||
    rune == 0x3099 ||
    rune == 0x309A ||
    rune == 0xFF9E ||
    rune == 0xFF9F ||
    rune == 0x30FC; // ー

/// Letters with no case in the common ranges: hiragana, CJK ideographs, Hangul.
bool _isUncasedLetter(int rune) =>
    (rune >= 0x3041 && rune <= 0x3096) ||
    (rune >= 0x30F7 && rune <= 0x30FA) ||
    (rune >= 0x3131 && rune <= 0x318E) ||
    (rune >= 0x3400 && rune <= 0x4DBF) ||
    (rune >= 0x4E00 && rune <= 0x9FFF) ||
    (rune >= 0xAC00 && rune <= 0xD7A3) ||
    rune == 0x3005 || // 々
    rune == 0x3007; // 〇

final RegExp _wordCharacter = RegExp(r'[\p{L}\p{N}\p{M}]', unicode: true);

bool _isWordRune(int rune) {
  // Latin letters with accents (but not × and ÷) skip the slower check.
  if (rune >= 0xC0 && rune <= 0x24F) return rune != 0xD7 && rune != 0xF7;
  return _wordCharacter.hasMatch(String.fromCharCode(rune));
}

// ---------- Hangul ----------

const int hangulLast = 0xD7A3; // 힣

/// The 19 initial consonants as compatibility jamo (what a keyboard types alone).
const String _initials = 'ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ';

/// The initial a final consonant becomes when it starts the next syllable (null for the
/// double finals such as ㄳ), indexed by the final's number 1–27.
const List<int?> _initialOfFinal = [
  null, 0, 1, null, 2, null, null, 3, 5, null, null, null, null, null, null, //
  null, 6, 7, null, 9, 10, 11, 12, 14, 15, 16, 17, 18,
];

bool isHangulSyllable(int unit) => unit >= hangulFirst && unit <= hangulLast;

/// The final consonant's number (0 when none).
int hangulFinal(int syllable) => (syllable - hangulFirst) % 28;

/// The initial consonant's number 0–18.
int hangulInitial(int syllable) => (syllable - hangulFirst) ~/ 28 ~/ 21;

/// The initial a final consonant becomes in the next syllable, or null.
int? hangulInitialOfFinal(int finalNumber) => _initialOfFinal[finalNumber];

/// True for words typed as initial consonants only ("ㅅㄹ").
bool isChoseongWord(String word) =>
    word.isNotEmpty &&
    word.codeUnits.every((u) => _initials.contains(String.fromCharCode(u)));

/// [folded] with every Hangul syllable replaced by its initial consonant ("사랑" → "ㅅㄹ"), the
/// same length, or null when it holds no Hangul syllable.
String? choseongOf(String folded) {
  if (!folded.codeUnits.any(isHangulSyllable)) return null;
  return String.fromCharCodes([
    for (final unit in folded.codeUnits)
      isHangulSyllable(unit) ? _initials.codeUnitAt(hangulInitial(unit)) : unit,
  ]);
}
