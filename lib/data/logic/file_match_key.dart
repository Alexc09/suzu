import 'text_fold.dart';

/// A loose form of a file or folder name for finding the same file in the library.
///
/// Files copied from a Mac often keep decomposed Unicode ("が" stored as
/// "か" + a separate voicing mark), while other tools store the composed
/// form. Dart has no Unicode normalisation, so both forms are reduced to the
/// same key: case and common Latin accents folded, combining marks dropped,
/// voiced kana mapped to their plain kana, and Korean syllables taken apart into their letters.
String fileMatchKey(String name) {
  final buffer = StringBuffer();
  for (final rune in foldCommonAccents(name).runes) {
    if (_isCombiningMark(rune)) continue;
    if (rune >= _firstHangulSyllable && rune <= _lastHangulSyllable) {
      _writeHangulLetters(buffer, rune - _firstHangulSyllable);
      continue;
    }
    buffer.writeCharCode(_plainKanaByVoiced[rune] ?? rune);
  }
  return buffer.toString();
}

// Korean syllables stand in the order of their letters (Unicode standard, section 3.12).
const int _firstHangulSyllable = 0xAC00;
const int _lastHangulSyllable = 0xD7A3;
const int _firstLeadingConsonant = 0x1100;
const int _firstVowel = 0x1161;
const int _beforeFirstTrailingConsonant = 0x11A7;
const int _vowelCount = 21;
const int _trailingCount = 28;

/// The syllable with this [index] as the separate letters that a Mac may store ("한" → ㅎ, ㅏ, ㄴ).
void _writeHangulLetters(StringBuffer buffer, int index) {
  buffer
    ..writeCharCode(_firstLeadingConsonant + index ~/ (_vowelCount * _trailingCount))
    ..writeCharCode(_firstVowel + index % (_vowelCount * _trailingCount) ~/ _trailingCount);
  final trailing = index % _trailingCount;
  if (trailing != 0) buffer.writeCharCode(_beforeFirstTrailingConsonant + trailing);
}

const int _kanaVoicingMark = 0x3099;
const int _kanaSemiVoicingMark = 0x309A;

bool _isCombiningMark(int rune) =>
    isCombiningAccent(rune) || rune == _kanaVoicingMark || rune == _kanaSemiVoicingMark;

/// Hiragana that take a voicing mark: the voiced form is the next code point.
const List<int> _voiceableHiragana = [
  0x304B, 0x304D, 0x304F, 0x3051, 0x3053, // か き く け こ
  0x3055, 0x3057, 0x3059, 0x305B, 0x305D, // さ し す せ そ
  0x305F, 0x3061, 0x3064, 0x3066, 0x3068, // た ち つ て と
];

/// Hiragana that also take a semi-voicing mark (next code point + 1).
const List<int> _semiVoiceableHiragana = [
  0x306F, 0x3072, 0x3075, 0x3078, 0x307B, // は ひ ふ へ ほ
];

/// Katakana sit this far after the matching hiragana.
const int _katakanaOffset = 0x60;

/// Voiced kana outside the regular pattern, mapped to their plain kana.
const Map<int, int> _irregularVoicedKana = {
  0x3094: 0x3046, // ゔ → う
  0x309E: 0x309D, // ゞ → ゝ
  0x30F4: 0x30A6, // ヴ → ウ
  0x30F7: 0x30EF, // ヷ → ワ
  0x30F8: 0x30F0, // ヸ → ヰ
  0x30F9: 0x30F1, // ヹ → ヱ
  0x30FA: 0x30F2, // ヺ → ヲ
  0x30FE: 0x30FD, // ヾ → ヽ
};

final Map<int, int> _plainKanaByVoiced = {
  for (final offset in [0, _katakanaOffset]) ...{
    for (final plain in _voiceableHiragana) plain + offset + 1: plain + offset,
    for (final plain in _semiVoiceableHiragana) ...{
      plain + offset + 1: plain + offset,
      plain + offset + 2: plain + offset,
    },
  },
  ..._irregularVoicedKana,
};
