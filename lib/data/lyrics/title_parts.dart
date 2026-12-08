import 'package:flutter/foundation.dart';

import '../logic/search_fold.dart';
import 'lyrics_config.dart';

/// One name a title holds ("Artist", "Song", "Film OST").
@immutable
class TitlePart {
  const TitlePart({required this.text, required this.names, required this.isContext});

  /// As written, without noise.
  final String text;

  /// Folded for comparing ([nameKey]): the whole name, and the Asian and the Latin half of a name
  /// written in both ("告白 Confession").
  final Set<String> names;

  /// Says where the song comes from (a film, a game, an opening) rather than who plays it.
  final bool isContext;

  /// The half of [text] written in (or not in) Asian letters; null when the name is not mixed.
  String? half({required bool asian}) {
    final halves = _scriptHalves(text);
    return halves == null ? null : (asian ? halves.asian : halves.latin);
  }
}

/// A title as videos and their downloads write it, taken apart: noise ("Official Video", "[MV]",
/// a track number, "feat. …") is gone, and the names are split at the separators and quotes.
/// Which name is the artist and which the song is not known; see `title_match.dart`.
@immutable
class TitleParts {
  const TitleParts({
    required this.parts,
    required this.bracketed,
    required this.languageVersions,
    required this.languageWords,
    required this.isInstrumental,
  });

  final List<TitlePart> parts;

  /// Names in round or square brackets: another spelling ("IU (아이유)"), a film, a covered artist.
  final List<TitlePart> bracketed;

  /// Which of [LyricsTitlesConfig.languageVersions] the title names: their words are different.
  final Set<int> languageVersions;

  /// The word in the title for each of [languageVersions] ("japanese"), for searching.
  final List<String> languageWords;

  /// The title says that nobody sings ("Instrumental", "Piano Cover").
  final bool isInstrumental;

  /// The parts that can be the artist or the song.
  List<TitlePart> get names => [
    for (final part in parts)
      if (!part.isContext) part,
  ];

  Iterable<TitlePart> get contexts =>
      parts.followedBy(bracketed).where((part) => part.isContext);
}

/// A name reduced for comparing: lower case, no accents, punctuation turned into single spaces.
String nameKey(String name) => foldForMatching(name).text;

TitleParts splitTitle(String title, LyricsTitlesConfig config) {
  final wholeKey = nameKey(title);
  final bracketed = <TitlePart>[];
  var text = _withPlainSigns(title).replaceAll(_featuring(config), ' ');
  text = text.replaceAllMapped(_brackets, (match) {
    final inside = _inside(match);
    final part = _isNoise(inside, config) ? null : _part(inside, config);
    if (part != null) bracketed.add(part);
    return ' ';
  });
  text = text.replaceAllMapped(
    _quoted,
    (match) => _isNoise(match[0]!, config) ? ' ' : '$_cut${_inside(match)}$_cut',
  );
  final pieces = [
    for (final piece in text.split(_separator))
      if (nameKey(piece).isNotEmpty) piece,
  ];
  if (pieces.length > 1 && _trackNumberAlone.hasMatch(pieces.first.trim())) pieces.removeAt(0);
  if (pieces.isNotEmpty) pieces[0] = pieces[0].trim().replaceFirst(_trackNumber, '');
  final parts = [for (final piece in pieces) ?_part(piece, config)];
  final languageMarks = {
    for (final (index, marks) in config.languageVersions.indexed)
      index: ?marks.where((mark) => _hasWords(wholeKey, mark)).firstOrNull,
  };
  return TitleParts(
    // A title that is only brackets or noise ("(Intro)", "Video") keeps all its words.
    parts: parts.isNotEmpty ? parts : [?_namedPart(title, config)],
    bracketed: bracketed,
    languageVersions: languageMarks.keys.toSet(),
    languageWords: [for (final mark in languageMarks.values) mark.split(' ').first],
    isInstrumental:
        config.instrumentalMarks.any((mark) => _hasWords(wholeKey, mark)) ||
        bracketed.any((part) => config.instrumentalBrackets.contains(nameKey(part.text))),
  );
}

/// What a pair of brackets or quotes holds.
String _inside(Match pair) => pair[0]!.substring(1, pair[0]!.length - 1);

/// An artist tag without guests and without what YouTube adds to a channel's name.
String cleanArtist(String artist, LyricsTitlesConfig config) {
  var text = _withPlainSigns(artist).replaceAll(_featuring(config), ' ').trim();
  for (final ending in config.channelEndings) {
    if (text.length > ending.length && text.toLowerCase().endsWith(ending)) {
      text = text.substring(0, text.length - ending.length).trim();
    }
  }
  return text;
}

/// The names in an artist tag: the whole tag, each artist of a list, and other spellings in
/// brackets or in a second script.
Set<String> artistNames(String artist, LyricsTitlesConfig config) {
  final text = cleanArtist(artist, config);
  final pieces = [
    text,
    text.replaceAll(_brackets, ' '),
    for (final match in _brackets.allMatches(text)) match[0]!,
    ...text.replaceAll(_brackets, ' ').split(_artistSeparator),
  ];
  return {
    for (final piece in pieces) ..._namesOf(piece),
  }..remove('');
}

/// Whether the words of [part] stand in a row in [whole], both folded. Asian text has no spaces
/// between words, so there any place counts.
bool _hasWords(String whole, String part) =>
    hasAsianLetters(part) ? whole.contains(part) : ' $whole '.contains(' $part ');

/// How much a folded name says: an Asian letter counts as [LyricsTitlesConfig.asianLetterWeight]
/// Latin letters.
int nameWeight(String name, LyricsTitlesConfig config) {
  var weight = 0;
  for (final letter in name.replaceAll(' ', '').runes) {
    weight += hasAsianLetters(String.fromCharCode(letter)) ? config.asianLetterWeight : 1;
  }
  return weight;
}

bool hasAsianLetters(String text) => _asianLetter.hasMatch(text);

const String _cut = '\u0001';
final _asianLetter = RegExp(r'[぀-ヿㄱ-ㆎ㐀-䶿一-鿿가-힣々]');
final _brackets = RegExp(r'\([^()]*\)|\[[^\[\]]*\]|\{[^{}]*\}');

/// Names in quotes. Straight and single quotes only around whole words ("don't" has none).
final _quoted = RegExp(
  '「[^」]*」|『[^』]*』|【[^】]*】|《[^》]*》|〈[^〉]*〉|“[^”]*”|"[^"]*"'
  r"|(?<=^|\s)['‘][^'‘’]+['’](?=\s|$)",
);

/// A dash, underscore, colon or slash only with spaces ("Jay-Z", "AC/DC" stay whole).
final _separator = RegExp('$_cut|\\s[-–—―~〜_:•·]+\\s|\\s/+|/+\\s|\\|');
final _artistSeparator = RegExp(r'[,;&/、×]|\s[xX]\s');
final _trackNumberAlone = RegExp(r'^\d{1,3}$');

/// "01 Song", "1. Song", "12) Song"; "7 Rings" may be a name and keeps its number here.
final _trackNumber = RegExp(r'^(0\d{1,2}[\s._)-]+|\d{1,3}[.)]\s*)(?=\S)');
final _maybeTrackNumber = RegExp(r'^\d{1,3} (?=\S)');
final _sizeOrYear = RegExp(r'^\d+(k|kbps|p|fps)?$');
final _edgeSigns = RegExp(r'^[\s\-–—_.,:;!~*]+|[\s\-–—_.,:;~*]+$');

/// Full-width signs as plain ones, also those yt-dlp writes for signs a file name can't hold.
String _withPlainSigns(String text) => String.fromCharCodes([
  for (final rune in text.runes)
    switch (rune) {
      0x3000 || 0xA0 => 0x20,
      0x29F8 || 0x2215 => 0x2F, // ⧸ ∕
      0xFF0F => 0x7C, // ／ separates names without spaces, as | does
      >= 0xFF01 && <= 0xFF5E => rune - 0xFEE0,
      _ => rune,
    },
]);

RegExp _featuring(LyricsTitlesConfig config) => RegExp(
  '[(\\[]?(?<![\\p{L}\\p{N}])(${config.featuringWords.map(RegExp.escape).join('|')})(\\.\\s*|\\s+)'
  '[^()\\[\\]|「『【"]*?(?=[()\\[\\]|「『【"]|\\s[-–—/]\\s|\$)[)\\]]?',
  caseSensitive: false,
  unicode: true,
);

bool _isNoise(String text, LyricsTitlesConfig config) {
  final words = nameKey(text).split(' ');
  return words.every(
    (word) => word.isEmpty || config.noiseWords.contains(word) || _sizeOrYear.hasMatch(word),
  );
}

TitlePart? _part(String raw, LyricsTitlesConfig config) {
  final text = _withoutNoisePhrases(raw.replaceAll(_edgeSigns, ''), config);
  return _namedPart(text, config);
}

TitlePart? _namedPart(String text, LyricsTitlesConfig config) {
  final key = nameKey(text);
  if (key.isEmpty) return null;
  final contextWords = [
    for (final word in config.contextWords)
      if (_hasWords(key, word)) word,
  ];
  final names = _namesOf(text);
  if (contextWords.isNotEmpty) {
    var place = ' $key ';
    for (final word in contextWords) {
      place = hasAsianLetters(word)
          ? place.replaceAll(word, ' ')
          : place.replaceAll(' $word ', ' ');
    }
    names.add(nameKey(place));
  }
  return TitlePart(text: text, names: names..remove(''), isContext: contextWords.isNotEmpty);
}

/// [text] without noise phrases at its start and end, again and again ("Song Official Video HD").
/// Also without "Japanese ver.", which [TitleParts.languageVersions] keeps.
String _withoutNoisePhrases(String text, LyricsTitlesConfig config) {
  var words = text.split(' ').where((word) => word.isNotEmpty).toList();
  bool isPhrase(Iterable<String> some) {
    final phrase = nameKey(some.join(' '));
    return config.noisePhrases.contains(phrase) ||
        config.languageVersions.any((marks) => marks.contains(phrase));
  }
  for (var isChanged = true; isChanged;) {
    isChanged = false;
    for (var count = words.length; count >= 1 && !isChanged; count--) {
      if (isPhrase(words.skip(words.length - count))) {
        words = words.sublist(0, words.length - count);
        isChanged = true;
      } else if (isPhrase(words.take(count))) {
        words = words.sublist(count);
        isChanged = true;
      }
    }
  }
  return words.join(' ').replaceAll(_edgeSigns, '');
}

Set<String> _namesOf(String text) {
  final key = nameKey(text);
  final halves = _scriptHalves(text);
  return {
    key,
    key.replaceFirst(_maybeTrackNumber, ''),
    if (halves != null) ...[nameKey(halves.asian), nameKey(halves.latin)],
  };
}

({String asian, String latin})? _scriptHalves(String text) {
  final words = text.split(' ').where((word) => nameKey(word).isNotEmpty);
  final asian = words.where(hasAsianLetters).join(' ');
  final latin = words.where((word) => !hasAsianLetters(word)).join(' ');
  return asian.isEmpty || latin.isEmpty ? null : (asian: asian, latin: latin);
}
