import '../logic/text_fold.dart';

/// A loose form of a file or folder name for matching saved tags to songs.
///
/// Files copied from a Mac often keep decomposed Unicode ("が" stored as
/// "か" + a separate voicing mark), while other tools store the composed
/// form. Dart has no Unicode normalisation, so both forms are reduced to the
/// same key: case and Latin accents folded, combining marks dropped, and
/// voiced kana mapped to their plain kana.
String fileMatchKey(String name) {
  final buffer = StringBuffer();
  for (final rune in foldForSearch(name).runes) {
    if (_isCombiningMark(rune)) continue;
    buffer.writeCharCode(_plainKanaByVoiced[rune] ?? rune);
  }
  return buffer.toString();
}

const int _combiningDiacriticsFirst = 0x0300;
const int _combiningDiacriticsLast = 0x036F;
const int _kanaVoicingMark = 0x3099;
const int _kanaSemiVoicingMark = 0x309A;

bool _isCombiningMark(int rune) =>
    (rune >= _combiningDiacriticsFirst && rune <= _combiningDiacriticsLast) ||
    rune == _kanaVoicingMark ||
    rune == _kanaSemiVoicingMark;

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
