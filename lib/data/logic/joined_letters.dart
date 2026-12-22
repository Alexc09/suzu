/// Letters stored in parts, as names from a Mac are: a kana and its voicing mark ("か" + "゙"), or the
/// single letters of a Hangul syllable. On screen they look the same as the whole letter.
library;

/// The whole letter that [rune] makes with what follows it in [text] from [next] on, and where the
/// text goes on after it; null when [rune] stands alone.
({int rune, int end})? joinedLetter(int rune, String text, int next) {
  if (next >= text.length) return null;
  final kana = _composeKana(rune, text.codeUnitAt(next));
  if (kana != null) return (rune: kana, end: next + 1);
  if (rune < _jamoLeadFirst || rune > _jamoLeadLast) return null;
  final vowel = text.codeUnitAt(next);
  if (vowel < _jamoVowelFirst || vowel > _jamoVowelLast) return null;
  final open =
      hangulFirst + ((rune - _jamoLeadFirst) * 21 + (vowel - _jamoVowelFirst)) * 28;
  final end = next + 1;
  final tail = end < text.length ? text.codeUnitAt(end) : 0;
  return tail >= _jamoTailFirst && tail <= _jamoTailLast
      ? (rune: open + tail - _jamoTailFirst + 1, end: end + 1)
      : (rune: open, end: end);
}

const int katakanaFirst = 0x30A1; // ァ
const int katakanaLast = 0x30F6; // ヶ
const int katakanaToHiragana = 0x60;

/// Kana that take the voiced mark (か → が); the last five also take the semi-voiced one (は → ぱ).
const String _voicedBases = 'かきくけこさしすせそたちつてとはひふへほ';
const String _semiVoicedBases = 'はひふへほ';
const int _hiraganaU = 0x3046; // う
const int _hiraganaVu = 0x3094; // ゔ

/// [base] with the (semi-)voiced [mark] that follows it composed in, or null.
int? _composeKana(int base, int mark) {
  final isVoiced = mark == 0x3099 || mark == 0xFF9E;
  final isSemiVoiced = mark == 0x309A || mark == 0xFF9F;
  if (!isVoiced && !isSemiVoiced) return null;
  final isKatakana = base >= katakanaFirst && base <= katakanaLast;
  final hiragana = isKatakana ? base - katakanaToHiragana : base;
  final shift = isKatakana ? katakanaToHiragana : 0;
  final kana = String.fromCharCode(hiragana);
  if (isVoiced && hiragana == _hiraganaU) return _hiraganaVu + shift;
  if (isVoiced && _voicedBases.contains(kana)) return base + 1;
  if (isSemiVoiced && _semiVoicedBases.contains(kana)) return base + 2;
  return null;
}

const int hangulFirst = 0xAC00; // 가
const int _jamoLeadFirst = 0x1100;
const int _jamoLeadLast = 0x1112;
const int _jamoVowelFirst = 0x1161;
const int _jamoVowelLast = 0x1175;
const int _jamoTailFirst = 0x11A8;
const int _jamoTailLast = 0x11C2;
