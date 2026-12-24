import 'dart:math';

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
  /// written in both ("告白 Confession"). Empty for a part number in brackets: the name before it
  /// holds it.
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
    this.quoted = const {},
    this.isAlbumNamed = false,
    required this.whole,
    required this.languageVersions,
    required this.languageWords,
    required this.isInstrumental,
  });

  final List<TitlePart> parts;

  /// Names in round or square brackets: another spelling ("IU (아이유)"), a film, a covered artist.
  final List<TitlePart> bracketed;

  /// What stands in Japanese quotes, folded ([nameKey]): in a sentence that is the song
  /// ("New by Artist! 『Song』 live").
  final Set<String> quoted;

  /// "Artist - Album 04. Song": the last name is the song.
  final bool isAlbumNamed;

  /// The title folded ([nameKey]) as one name, for songs with a separator in their name.
  final String whole;

  /// Which of [LyricsTitlesConfig.languageVersions] the title names: their words are different.
  final Set<int> languageVersions;

  /// The word in the title for each of [languageVersions] ("japanese"), for searching.
  final List<String> languageWords;

  /// The title says that nobody sings ("Instrumental", "Piano Cover").
  final bool isInstrumental;

  /// The parts that can be the artist or the song. When the title names only a film or game
  /// outside the brackets ("Film OP [Song]"), the song is in the brackets.
  List<TitlePart> get names {
    bool canBeName(TitlePart part) => !part.isContext;
    final outside = parts.where(canBeName).toList();
    return outside.isNotEmpty ? outside : bracketed.where(canBeName).toList();
  }

  /// The other spelling of the only name: what the brackets hold in the other script
  /// ("Confession (告白)"). Null when they hold several names: one of them may be a guest's.
  TitlePart? get otherSpelling {
    if (names.length != 1) return null;
    final inOtherScript = [
      for (final part in bracketed)
        if (!part.isContext &&
            part.names.isNotEmpty &&
            part != names.single &&
            hasAsianLetters(part.text) != hasAsianLetters(names.single.text))
          part,
    ];
    return inOtherScript.length == 1 ? inOtherScript.single : null;
  }

  /// The only one of [names] in Japanese quotes, or null.
  TitlePart? get quotedName {
    final inQuotes = names.where((part) => quoted.contains(nameKey(part.text))).toList();
    return inQuotes.length == 1 ? inQuotes.single : null;
  }

  Iterable<TitlePart> get contexts =>
      parts.followedBy(bracketed).where((part) => part.isContext);
}

/// A name reduced for comparing: lower case, no accents, punctuation turned into single spaces, and
/// one spelling of a part number ("Pt. 2", "Part II" and "Part Two" are "part 2").
String nameKey(String name) => foldForMatching(name).text.replaceAllMapped(
  _numberedPart,
  (match) => 'part ${_partNumbers[match[1]] ?? match[1]}',
);

/// Takes [title] apart. [folder] is the song's album tag, which Android fills with the folder's
/// name when the file has none: next to another name, a part that names it is where the song comes
/// from ("Song - Film" in the folder "Film").
///
/// Two ways to read it differently: without [cutsAtContextWords] "Never Ending Story" stays one
/// name, and with [keepsNoiseNames] "Artist - Full" has a song "Full".
TitleParts splitTitle(
  String title,
  LyricsTitlesConfig config, {
  String folder = '',
  bool cutsAtContextWords = true,
  bool keepsNoiseNames = false,
}) {
  final wholeKey = nameKey(title);
  final bracketed = <TitlePart>[];
  var text = _withPlainSigns(title)
      .replaceFirst(_videoId, '')
      .replaceAll(_featuring(config), ' ');
  // Inner brackets first: "Song (other spelling (Live))".
  while (_brackets.hasMatch(text)) {
    text = text.replaceAllMapped(_brackets, (match) {
      final inside = _inside(match).replaceAll(_cut, ' ');
      if (_partMarkOf(inside, config) case final mark?) {
        bracketed.add(TitlePart(text: inside, names: const {}, isContext: false));
        return '$_cut$_attached$mark$_cut';
      }
      final part = isNoise(inside, config) ? null : _part(inside, config, isBracketed: true);
      if (part != null) bracketed.add(part);
      return _cut;
    });
  }
  final quoted = {
    for (final match in _japaneseQuotes.allMatches(text)) nameKey(_inside(match)),
  };
  text = text.replaceAllMapped(
    _quoted,
    (match) => isNoise(match[0]!, config) ? _cut : '$_cut${_inside(match)}$_cut',
  );
  final uncut = text.split(_separator).where((piece) => nameKey(piece).isNotEmpty);
  List<String> cut(int index, String piece) {
    final atNumber = index == 0 ? null : _cutAtTrackNumber(piece, config);
    return atNumber ?? _cutAtContextWords(piece, config);
  }

  final pieces = _withPartMarks([
    for (final (index, piece) in uncut.indexed)
      if (cutsAtContextWords) ...cut(index, piece) else piece,
  ], config);
  final isAlbumNamed = pieces.any((piece) => piece.endsWith(_album));
  if (pieces.length > 1 && _trackNumberAlone.hasMatch(pieces.first.trim())) pieces.removeAt(0);
  // "Film - 02 - Song"; with two pieces the number may be the song ("Artist - 22").
  if (pieces.length > 2) pieces.removeWhere((piece) => _trackNumberAlone.hasMatch(piece.trim()));
  if (pieces.isNotEmpty) pieces[0] = pieces[0].trim().replaceFirst(_trackNumber, '');
  TitlePart? partOf(String piece) {
    if (piece.endsWith(_album)) {
      final album = piece.replaceFirst(_album, '');
      return TitlePart(text: album, names: _namesOf(album), isContext: true);
    }
    final isUncut = !cutsAtContextWords && _cutAtContextWords(piece, config).length > 1;
    final part = _part(piece, config, isWholeName: isUncut);
    if (part != null || !keepsNoiseNames) return part;
    final word = piece.replaceAll(_edgeSigns, '');
    return word.contains(' ') ? null : _namedPart(word, config);
  }

  var parts = [for (final piece in pieces) ?partOf(piece)];
  // "Film OST - 12 Song"
  if (parts.length > 1 && parts.first.isContext) {
    parts = [
      for (final part in parts)
        part.isContext || !_maybeTrackNumber.hasMatch(part.text)
            ? part
            : TitlePart(
                text: part.text.replaceFirst(_maybeTrackNumber, ''),
                names: part.names,
                isContext: false,
              ),
    ];
  }
  final languageMarks = {
    for (final (index, marks) in config.languageVersions.indexed)
      index: ?marks.where((mark) => hasWords(wholeKey, mark)).firstOrNull,
  };
  return TitleParts(
    // A title that is only brackets or noise ("(Intro)", "Video") keeps all its words.
    parts: parts.isNotEmpty
        ? _withFolderAsContext(parts, folder, config)
        : [?_namedPart(title, config)],
    bracketed: bracketed,
    quoted: quoted,
    isAlbumNamed: isAlbumNamed,
    whole: wholeKey,
    languageVersions: languageMarks.keys.toSet(),
    languageWords: [for (final mark in languageMarks.values) mark.split(' ').first],
    isInstrumental:
        config.instrumentalMarks.any((mark) => hasWords(wholeKey, mark)) ||
        _asides(title).any(
          (aside) => config.instrumentalAsides.any((mark) => hasWords(nameKey(aside), mark)),
        ) ||
        bracketed.any((part) => config.instrumentalBrackets.contains(nameKey(part.text))),
  );
}

/// "part 2" when [text] says only which part of a song this is ("Pt. 2", "Live, Part II").
String? _partMarkOf(String text, LyricsTitlesConfig config) {
  final key = nameKey(text)
      .split(' ')
      .where((word) => !config.noiseWords.contains(word))
      .join(' ');
  return _onlyPart.hasMatch(key) ? key : null;
}

/// [pieces] with each part number added to the name before it, because another part is another song.
/// After a dash it also stays a piece of its own: "Artist - Part II" is a song too.
List<String> _withPartMarks(List<String> pieces, LyricsTitlesConfig config) {
  final marked = <String>[];
  for (final piece in pieces) {
    final mark = _partMarkOf(piece, config);
    if (mark != null && marked.isNotEmpty) marked.last += '$_attached$mark';
    if (!piece.startsWith(_attached)) marked.add(piece);
  }
  return marked;
}

/// What [title] holds in brackets and after a dash: "Song (Karaoke)", "Song - Karaoke Version".
Iterable<String> _asides(String title) {
  final text = _withPlainSigns(title);
  return [
    for (final match in _asideBrackets.allMatches(text)) match[0]!,
    ...text.split(_dash).skip(1),
  ];
}

/// "Film Opening 2 Song" as "Film Opening 2" and "Song". A piece that starts or ends with the
/// context word stays whole.
List<String> _cutAtContextWords(String piece, LyricsTitlesConfig config) {
  final words = piece.split(' ').where((word) => nameKey(word).isNotEmpty).toList();
  for (var start = 1; start < words.length - 1; start++) {
    var end = start;
    for (var count = _contextWordsAt(words, start, config); count > 0;) {
      end += count;
      count = _contextWordsAt(words, end, config);
    }
    if (end == start) continue;
    if (end < words.length && _trackNumberAlone.hasMatch(words[end])) end++;
    final after = words.skip(end).join(' ');
    if (isNoise(after, config)) return [piece];
    return [words.take(end).join(' '), after];
  }
  return [piece];
}

/// "Album 04. Song" as the album and the song; null when [piece] has no such number.
List<String>? _cutAtTrackNumber(String piece, LyricsTitlesConfig config) {
  final number = _trackNumberInside.firstMatch(piece);
  if (number == null) return null;
  final song = piece.substring(number.end);
  return isNoise(song, config) ? null : ['${piece.substring(0, number.start)}$_album', song];
}

/// How many of [words] from [start] on are one context word or phrase, the longest; 0 for none.
int _contextWordsAt(List<String> words, int start, LyricsTitlesConfig config) {
  for (var count = min(words.length - start, _longestContextPhrase); count > 0; count--) {
    final phrase = words.skip(start).take(count).join(' ');
    if (config.contextWords.contains(nameKey(phrase)) && !_isShortInSmallLetters(phrase)) {
      return count;
    }
  }
  return 0;
}

/// "OP" and "ED" are an opening and an ending, "Ed" is a name.
bool _isShortInSmallLetters(String word) =>
    word.replaceAll(_digits, '').length <= 2 && word != word.toUpperCase();

List<TitlePart> _withFolderAsContext(
  List<TitlePart> parts,
  String folder,
  LyricsTitlesConfig config,
) {
  final key = folderKey(folder, config);
  bool isFolder(TitlePart part) =>
      key != null && part.names.any((name) => hasWords(name, key) || name == key);
  if (parts.where((part) => !part.isContext && !isFolder(part)).isEmpty) return parts;
  return [
    for (final part in parts)
      part.isContext || !isFolder(part)
          ? part
          : TitlePart(text: part.text, names: {...part.names, key!}, isContext: true),
  ];
}

/// The folded name of the song's album tag or folder when it says where the song comes from or
/// who plays it; null for a folder such as "Music", "Greatest Hits 2" or a very short name.
String? folderKey(String folder, LyricsTitlesConfig config) {
  final key = nameKey(folder);
  final saysNothing = key.split(' ').every(
    (word) =>
        _sizeOrYear.hasMatch(word) ||
        config.folderWords.contains(word.replaceFirst(_digitsAtEnd, '')) ||
        config.noiseWords.contains(word),
  );
  return saysNothing || nameWeight(key, config) < config.folderNameMinWeight ? null : key;
}

/// [text] without its brackets.
String _withoutBrackets(String text) => text.replaceAll(RegExp(r'[()\[\]]'), '').trim();

/// What a pair of brackets or quotes holds.
String _inside(Match pair) => pair[0]!.substring(1).replaceFirst(_closingSign, '');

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

/// The names in an artist tag: the whole tag, each artist of a list, guests, and other spellings
/// in brackets or in a second script.
Set<String> artistNames(String artist, LyricsTitlesConfig config) {
  final text = cleanArtist(artist, config);
  final pieces = [
    text,
    for (final guests in _featuring(config).allMatches(_withPlainSigns(artist)))
      ..._withoutBrackets(guests[0]!).split(' ').skip(1).join(' ').split(_artistSeparator),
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
bool hasWords(String whole, String part) =>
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

/// Whether any of [names] and [artists] are written in the same script. When not, they may be one
/// artist.
bool canCompareArtists(Set<String> names, Set<String> artists) => names.any(
  (name) => artists.any((artist) => hasAsianLetters(name) == hasAsianLetters(artist)),
);

/// Whether one of [names] and one of [artists] are the same artist: the same words in any order
/// ("Kenshi Yonezu"), or one inside the other ("Queen" in "Queen Official").
bool isSameArtist(Set<String> names, Set<String> artists, LyricsTitlesConfig config) {
  for (final name in names) {
    for (final artist in artists) {
      if (name == artist || _sortedWords(name) == _sortedWords(artist)) return true;
      final (shorter, longer) = name.length < artist.length ? (name, artist) : (artist, name);
      // Asian text has no spaces between words, so there a name must be long enough to be one.
      final isAsianName = hasAsianLetters(shorter) &&
          nameWeight(shorter, config) >= config.nameAloneMinWeight &&
          longer.contains(shorter);
      if (isAsianName ||
          nameWeight(shorter, config) >= config.partNameMinWeight &&
              ' $longer '.contains(' $shorter ')) {
        return true;
      }
    }
  }
  return false;
}

String _sortedWords(String name) => (name.split(' ')..sort()).join(' ');

bool hasAsianLetters(String text) => _asianLetter.hasMatch(text);

const String _cut = '\u0001';

/// Stands before a part number that belongs to the name before it (see [_withPartMarks]).
const String _attached = '\u0002';

/// Stands behind an album's name (see [_cutAtTrackNumber]).
const String _album = '\u0003';
const String _asian = '[぀-ヿㄱ-ㆎ㐀-䶿一-鿿가-힣々]';
final _asianLetter = RegExp(_asian);

/// Round, square and curly brackets. A long title is often cut off before the last one closes.
final _brackets = RegExp(r'\([^()]*(?:\)|$)|\[[^\[\]]*(?:\]|$)|\{[^{}]*(?:\}|$)');
final _closingSign = RegExp('[\\)\\]}」』】》〉”"\'’]\$');

final _japaneseQuotes = RegExp('「[^」]*」|『[^』]*』');

/// Names in quotes. Straight and single quotes only around whole words ("don't" has none).
final _quoted = RegExp(
  '「[^」]*」|『[^』]*』|【[^】]*】|《[^》]*》|〈[^〉]*〉|“[^”]*”|"[^"]*"'
  r"|(?<=^|\s)['‘][^'‘’]+['’](?=\s|$)",
);

/// A dash, underscore, colon or slash only with spaces ("Jay-Z", "AC/DC" stay whole).
/// One space is enough for a dash, and none next to an Asian letter. A bracket without its other
/// half also cuts.
final _separator = RegExp(
  '$_cut|\\s[-–—―~〜_:•·]+\\s|\\s[-–—]+(?=\\S)|(?<=\\S)[-–—]+\\s'
  '|(?<=$_asian)[-–—](?=\\S)|(?<=\\S)[-–—](?=$_asian)'
  '|\\s/+|/+\\s|\\||[()\\[\\]{}「」『』【】《》]',
);
/// "Song Name歌名" without a space. One Latin letter may belong to the Asian word ("Tシャツ").
final _scriptChange = RegExp('(?<=[a-z]{2})(?=$_asian)|(?<=$_asian)(?=[A-Za-z]{2})');
final _artistSeparator = RegExp(r'[,;&/、×]|\s[xX]\s');

/// The id yt-dlp puts after a video's name: 11 signs, not all small letters ("[performance]").
final _videoId = RegExp(r'\s*\[(?=[^\]]*[A-Z0-9_-])[A-Za-z0-9_-]{11}\]\s*$');
final _digits = RegExp(r'\d');
final _digitsAtEnd = RegExp(r'\d+$');
final _dash = RegExp(r'\s[-–—―]+\s*|[-–—―]+\s');
final _asideBrackets = RegExp(r'\([^()]*\)?|\[[^\[\]]*\]?|\{[^{}]*\}?|【[^】]*】?');
const int _longestContextPhrase = 5;

/// Folded: "pt 2", "part ii", "pts 1".
final _numberedPart = RegExp(
  '(?<= |^)(?:pt|part)s? ?(\\d+|${_partNumbers.keys.join('|')})(?= |\$)',
);
const Map<String, int> _partNumbers = {
  'i': 1, 'ii': 2, 'iii': 3, 'iv': 4, 'v': 5, 'vi': 6, 'vii': 7, 'viii': 8, 'ix': 9, 'x': 10, //
  'one': 1, 'two': 2, 'three': 3, 'four': 4, 'five': 5, //
  'six': 6, 'seven': 7, 'eight': 8, 'nine': 9, 'ten': 10,
};

/// A [nameKey] that is only a part: "part 2", "part b", "part 1 of 3", "part 1 5".
final _onlyPart = RegExp(r'^part (?:\d+|[a-z])(?: (?:of |and )?\d+)*$');
final _trackNumberAlone = RegExp(r'^\d{1,3}$');

/// "01 Song", "1. Song", "12) Song"; "7 Rings" may be a name and keeps its number here.
final _trackNumber = RegExp(r'^(0\d{1,2}[\s._)-]+|\d{1,3}[.)]\s*)(?=\S)');

/// " 04. " with a name before it. One digit may be part of a name ("Symphony No 5. Finale").
final _trackNumberInside = RegExp(r'(?<=\S)\s+\d{2}\.\s*(?=[^\d\s])');
final _maybeTrackNumber = RegExp(r'^\d{1,3} (?=\S)');
final _numberAtEnd = RegExp(r' \d{1,3}$');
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
  '[(\\[]?(?<![\\p{L}\\p{N}])(?:${config.featuringWords.map(_featuringWord).join('|')})'
  '[^()\\[\\]|「『【"]*?(?=[()\\[\\]|「『【"]|\\s[-–—/]\\s|\$)[)\\]]?',
  caseSensitive: false,
  unicode: true,
);

/// "feat" also stands for "feat."; "vo." needs its dot, because "Vo" is a word in some languages.
String _featuringWord(String word) =>
    word.endsWith('.') ? '${RegExp.escape(word)}\\s*' : '${RegExp.escape(word)}(?:\\.\\s*|\\s+)';

/// Whether [text] holds only words that say nothing about the song ([LyricsTitlesConfig.noiseWords])
/// and numbers.
bool isNoise(String text, LyricsTitlesConfig config) {
  final words = nameKey(text).split(' ');
  return words.every(
    (word) => word.isEmpty || config.noiseWords.contains(word) || _sizeOrYear.hasMatch(word),
  );
}

TitlePart? _part(
  String raw,
  LyricsTitlesConfig config, {
  bool isBracketed = false,
  bool isWholeName = false,
}) {
  final [name, ...marks] = raw.split(_attached);
  final mark = marks.join(' ');
  final text = _withoutNoisePhrases(name.replaceAll(_edgeSigns, ''), config);
  if (isWholeName) return TitlePart(text: text, names: _namesOf('$text $mark'), isContext: false);
  return _namedPart(text, config, isBracketed: isBracketed, partMark: mark);
}

/// [partMark] goes into the names to compare, but not into the text to search: a record may write
/// it in another way.
TitlePart? _namedPart(
  String text,
  LyricsTitlesConfig config, {
  bool isBracketed = false,
  String partMark = '',
}) {
  final key = nameKey(text);
  if (key.isEmpty) return null;
  final contextWords = [
    for (final word in config.contextWords)
      if (hasWords(key, word) && !_isOnlyInSmallLetters(text, word)) word,
    if (isBracketed)
      for (final word in config.bracketContextWords)
        if (hasWords(key, word)) word,
  ];
  final names = _namesOf(contextWords.isEmpty ? '$text $partMark' : text);
  if (contextWords.isNotEmpty) {
    var place = ' $key ';
    for (final word in contextWords) {
      place = hasAsianLetters(word)
          ? place.replaceAll(word, ' ')
          : place.replaceAll(' $word ', ' ');
    }
    names.add(nameKey(place));
    names.add(nameKey(place).replaceFirst(_numberAtEnd, ''));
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

/// Whether the short context word [word] ("ed") stands in [text] only as a name ("Ed").
bool _isOnlyInSmallLetters(String text, String word) => text
    .split(' ')
    .where((written) => nameKey(written) == word)
    .every(_isShortInSmallLetters) &&
    text.split(' ').any((written) => nameKey(written) == word);

Set<String> _namesOf(String text) {
  final key = nameKey(text);
  final halves = _scriptHalves(text);
  // Each half is the same part of the song: "紙の船 Paper Boat Pt. 2".
  final partMark = _numberedPart.firstMatch(key)?[0];
  String? nameOf(String half) {
    final name = nameKey(half);
    if (partMark == null || name.endsWith(' $partMark')) return name;
    return name == partMark ? null : '$name $partMark';
  }

  return {
    key,
    key.replaceFirst(_maybeTrackNumber, ''),
    if (halves != null) ...[?nameOf(halves.asian), ?nameOf(halves.latin)],
  };
}

({String asian, String latin})? _scriptHalves(String text) {
  final words = text
      .replaceAll(_scriptChange, ' ')
      .split(' ')
      .where((word) => nameKey(word).isNotEmpty);
  final asian = words.where(hasAsianLetters).join(' ');
  final latin = words.where((word) => !hasAsianLetters(word)).join(' ');
  return asian.isEmpty || latin.isEmpty ? null : (asian: asian, latin: latin);
}
