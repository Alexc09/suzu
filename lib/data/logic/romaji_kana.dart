// Romaji to hiragana for Search, so "hotaru" finds ほたる and ホタル (katakana is folded to
// hiragana by `search_fold.dart`). Kana only: kanji need a reading dictionary.
//
// Reads Hepburn ("shi", "chi", "tsu", "fu", "ji", "sha") and the common Kunrei and keyboard
// spellings ("si", "ti", "tu", "hu", "zi", "sya", "tya", "jya"), double consonants as small っ
// ("kitte" → きって), and "n" before a consonant or at the end as ん. A word typed only halfway
// ("hotar") drops the unfinished letters at its end ("ほた").

const Map<String, String> _syllables = {
  'a': 'あ', 'i': 'い', 'u': 'う', 'e': 'え', 'o': 'お', //
  'ka': 'か', 'ki': 'き', 'ku': 'く', 'ke': 'け', 'ko': 'こ',
  'ga': 'が', 'gi': 'ぎ', 'gu': 'ぐ', 'ge': 'げ', 'go': 'ご',
  'sa': 'さ', 'si': 'し', 'shi': 'し', 'su': 'す', 'se': 'せ', 'so': 'そ',
  'za': 'ざ', 'zi': 'じ', 'ji': 'じ', 'zu': 'ず', 'ze': 'ぜ', 'zo': 'ぞ',
  'ta': 'た', 'ti': 'ち', 'chi': 'ち', 'tu': 'つ', 'tsu': 'つ', 'te': 'て',
  'to': 'と',
  'da': 'だ', 'di': 'ぢ', 'du': 'づ', 'de': 'で', 'do': 'ど',
  'na': 'な', 'ni': 'に', 'nu': 'ぬ', 'ne': 'ね', 'no': 'の',
  'ha': 'は', 'hi': 'ひ', 'hu': 'ふ', 'fu': 'ふ', 'he': 'へ', 'ho': 'ほ',
  'ba': 'ば', 'bi': 'び', 'bu': 'ぶ', 'be': 'べ', 'bo': 'ぼ',
  'pa': 'ぱ', 'pi': 'ぴ', 'pu': 'ぷ', 'pe': 'ぺ', 'po': 'ぽ',
  'ma': 'ま', 'mi': 'み', 'mu': 'む', 'me': 'め', 'mo': 'も',
  'ya': 'や', 'yu': 'ゆ', 'yo': 'よ',
  'ra': 'ら', 'ri': 'り', 'ru': 'る', 're': 'れ', 'ro': 'ろ',
  'wa': 'わ', 'wo': 'を', 'vu': 'ゔ',
  'kya': 'きゃ', 'kyu': 'きゅ', 'kyo': 'きょ',
  'gya': 'ぎゃ', 'gyu': 'ぎゅ', 'gyo': 'ぎょ',
  'sha': 'しゃ', 'shu': 'しゅ', 'sho': 'しょ', 'she': 'しぇ',
  'sya': 'しゃ', 'syu': 'しゅ', 'syo': 'しょ',
  'ja': 'じゃ', 'ju': 'じゅ', 'jo': 'じょ', 'je': 'じぇ',
  'jya': 'じゃ', 'jyu': 'じゅ', 'jyo': 'じょ',
  'zya': 'じゃ', 'zyu': 'じゅ', 'zyo': 'じょ',
  'cha': 'ちゃ', 'chu': 'ちゅ', 'cho': 'ちょ', 'che': 'ちぇ',
  'tya': 'ちゃ', 'tyu': 'ちゅ', 'tyo': 'ちょ',
  'cya': 'ちゃ', 'cyu': 'ちゅ', 'cyo': 'ちょ',
  'nya': 'にゃ', 'nyu': 'にゅ', 'nyo': 'にょ',
  'hya': 'ひゃ', 'hyu': 'ひゅ', 'hyo': 'ひょ',
  'bya': 'びゃ', 'byu': 'びゅ', 'byo': 'びょ',
  'pya': 'ぴゃ', 'pyu': 'ぴゅ', 'pyo': 'ぴょ',
  'mya': 'みゃ', 'myu': 'みゅ', 'myo': 'みょ',
  'rya': 'りゃ', 'ryu': 'りゅ', 'ryo': 'りょ',
  'fa': 'ふぁ', 'fi': 'ふぃ', 'fe': 'ふぇ', 'fo': 'ふぉ',
};

const String _vowels = 'aiueo';

/// [word] (lower-case ASCII letters) as hiragana, or null when it is not romaji.
String? romajiToHiragana(String word) {
  if (word.isEmpty || !RegExp(r'^[a-z]+$').hasMatch(word)) return null;
  final out = StringBuffer();
  var i = 0;
  while (i < word.length) {
    final letter = word[i];
    final next = i + 1 < word.length ? word[i + 1] : null;
    if (letter == 'n' && !_vowels.contains(next ?? 'x') && next != 'y') {
      // ん: before a consonant, at the end, or written "nn" before a consonant or the end.
      out.write('ん');
      final afterNext = i + 2 < word.length ? word[i + 2] : null;
      final isDoubled =
          next == 'n' &&
          (afterNext == null ||
              (!_vowels.contains(afterNext) && afterNext != 'y'));
      i += isDoubled ? 2 : 1;
      continue;
    }
    if (next != null &&
        !_vowels.contains(letter) &&
        (letter == next || (letter == 't' && next == 'c'))) {
      out.write('っ'); // "kk", "tt", "tch": a small tsu
      i++;
      continue;
    }
    final (kana, length) = _syllableAt(word, i);
    if (kana == null) {
      // A syllable still being typed at the end ("hotar") is left out; anything else is not
      // romaji ("test").
      final rest = word.substring(i);
      final isUnfinishedEnd = _syllables.keys.any(
        (key) => key.length > rest.length && key.startsWith(rest),
      );
      return isUnfinishedEnd && out.isNotEmpty ? out.toString() : null;
    }
    out.write(kana);
    i += length;
  }
  return out.toString();
}

/// The longest syllable starting at [at], and how many letters it takes.
(String?, int) _syllableAt(String word, int at) {
  for (var length = 3; length >= 1; length--) {
    if (at + length > word.length) continue;
    final kana = _syllables[word.substring(at, at + length)];
    if (kana != null) return (kana, length);
  }
  return (null, 0);
}
