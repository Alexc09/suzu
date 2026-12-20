import 'dart:math';

import 'lrclib_record.dart';
import 'lyrics_config.dart';
import 'title_parts.dart';

/// One `/api/search` request for a title.
typedef TitleSearch = Map<String, String>;

/// The searches worth sending for [title] with the [artist] tag (empty when there is none), best
/// first. `q` finds records that have every word somewhere (title, artist or album), so one search
/// covers "Artist - Song" and "Song - Artist". [folder] is the [folderKey], a hint where the song
/// comes from.
List<TitleSearch> searchesFor(TitleParts title, {String artist = '', String? folder}) {
  final names = title.names;
  final contexts = title.contexts.toList();
  // With "japanese" for a Japanese version: LRCLIB sends few records, and without it they are all
  // the original.
  String joined(Iterable<TitlePart> parts) =>
      [...parts.map((part) => part.text), ...title.languageWords].join(' ');

  /// The film or game without the context word, if there is one.
  String originOf(TitlePart context) => context.names.last;

  /// Every name in one script, where the title gives it ("IU(아이유) - LILAC(라일락)").
  String? inOneScript({required bool asian}) {
    final inScript = [
      for (final part in names)
        ?(part.half(asian: asian) ?? (hasAsianLetters(part.text) == asian ? part.text : null)),
    ];
    final texts = inScript.length > 1
        ? inScript
        : [for (final part in names) part.half(asian: asian) ?? part.text];
    final others = [
      for (final part in title.bracketed)
        if (!part.isContext && hasAsianLetters(part.text) == asian) part.text,
    ];
    if (names.length > 1 && others.length == names.length) return others.join(' ');
    return names.any((part) => part.half(asian: asian) != null) ? texts.join(' ') : null;
  }

  return <TitleSearch>[
    if (names.length == 1) ...[
      if (artist.isNotEmpty) {'track_name': names.single.text, 'artist_name': artist},
      if (contexts.isNotEmpty) ...[
        {'q': '${names.single.text} ${originOf(contexts.first)}'},
        for (final asian in [true, false])
          if (names.single.half(asian: asian) case final String half)
            {'q': '$half ${originOf(contexts.first)}'},
      ],
      if (title.languageWords.isEmpty) {'track_name': names.single.text},
      if (title.otherSpelling case final other?) {'track_name': other.text},
      for (final other in title.bracketed)
        if (!other.isContext && other != names.single && other != title.otherSpelling)
          {'q': '${names.single.text} ${other.text}'},
      if (folder != null) {'q': '${names.single.text} $folder'},
    ],
    // One word alone was searched as a title already.
    if (names.isNotEmpty && joined(names).contains(' ')) {'q': joined(names)},
    if (names.length == 2 && contexts.isNotEmpty)
      for (final name in names) {'q': '${name.text} ${originOf(contexts.first)}'},
    if (names.length > 2) ...[
      {'q': joined(names.take(2))},
      {'q': joined(names.skip(names.length - 2))},
    ],
    for (final asian in [true, false])
      if (inOneScript(asian: asian) case final String text) {'q': text},
    if (names.isEmpty) {'q': joined(title.parts)},
    // The artist may be written in another script on LRCLIB.
    if (names.length == 2)
      for (final name in names.reversed) {'track_name': name.text},
    // "Singer, a remark [Song]"
    if (names.length > 1)
      for (final part in title.bracketed)
        if (!part.isContext && !names.contains(part)) {'q': '${names.last.text} ${part.text}'},
  ];
}

/// [searches] without those that only repeat an earlier one in other signs or capitals.
List<TitleSearch> withoutRepeats(List<TitleSearch> searches) {
  final seen = <String>{};
  return [
    for (final search in searches)
      if (seen.add([for (final entry in search.entries) '${entry.key} ${nameKey(entry.value)}'].join('|')))
        search,
  ];
}

/// A record judged right for a song. [timesFit] is false when its length differs so much that
/// its words are right but its times are not.
typedef TitleMatch = ({LrclibRecord record, bool timesFit});

/// The record in [records] that is the song in [title] (with the [artist] tag, empty when there
/// is none), or null. A wrong song's lyrics are worse than none, so a record needs the song's name
/// and one more thing:
/// - its artist is named in the title too (or in the song's artist tag), or its album is the film
///   or game the title names: then its length may differ by
///   [LyricsTitlesConfig.maxDurationDifferenceSec], without its times beyond [maxTimedGapSec];
/// - its length fits within [maxTimedGapSec], and its album, artist or film is the song's
///   [folder] (a [folderKey]);
/// - its length fits, the records with that name have the same words, the name is long enough to
///   be rare, and no artist is known that could be compared: none is named, or only in another
///   script ("Hanako" and "花子").
TitleMatch? bestTitleMatch(
  List<LrclibRecord> records,
  TitleParts title, {
  required String artist,
  String? folder,
  required int durationMs,
  required int maxTimedGapSec,
  required LyricsTitlesConfig config,
}) {
  final songSec = durationMs / 1000;
  final candidates = [
    for (final record in records)
      ?_judge(record, title, artistNames(artist, config), folder, songSec, config),
  ];
  List<_Candidate> fitting(Iterable<_Candidate> some) => [
    for (final candidate in some)
      if ((candidate.gapSec ?? double.infinity) <= maxTimedGapSec) candidate,
  ];

  final named = [
    for (final candidate in candidates)
      if ((candidate.hasNamedArtist || candidate.hasNamedOrigin) &&
          (candidate.gapSec ?? 0) <= config.maxDurationDifferenceSec)
        candidate,
  ];
  if (named.isNotEmpty) {
    final originals = [
      for (final candidate in named)
        if (candidate.hasNamedArtist || !candidate.isLikelyCover) candidate,
    ];
    return _best(fitting(originals).isEmpty ? named : originals, maxTimedGapSec);
  }

  final inFolder = fitting(candidates.where((candidate) => candidate.isFromFolder));
  if (inFolder.isNotEmpty) return _best(inFolder, maxTimedGapSec);

  final sameName = [
    for (final candidate in candidates)
      if (candidate.hasRareName) candidate,
  ];
  final alone = fitting(sameName);
  if (alone.isEmpty) return null;
  // The artist most records name: a cover has the same words, but its own times.
  int recordsBySameArtist(_Candidate candidate) =>
      sameName.where((other) => _fits(other.artists, candidate.artists, config)).length;
  final most = alone.map(recordsBySameArtist).reduce(max);
  final best = _best([
    for (final candidate in alone)
      if (recordsBySameArtist(candidate) == most) candidate,
  ], maxTimedGapSec);
  return _agree(best.record, sameName, config.nameAloneMinAgreement, config) &&
          _agree(best.record, alone, config.sameLengthMinAgreement, config)
      ? best
      : null;
}

/// What speaks for a record being the song in a title; see [bestTitleMatch].
class _Candidate {
  const _Candidate({
    required this.record,
    required this.artists,
    required this.gapSec,
    required this.hasNamedArtist,
    required this.hasNamedOrigin,
    required this.isFromFolder,
    required this.hasRareName,
    required this.isLikelyCover,
  });

  final LrclibRecord record;
  final Set<String> artists;

  /// Null when a length is unknown.
  final double? gapSec;

  /// Whether the title or the artist tag names the record's artist.
  final bool hasNamedArtist;

  /// Whether the title names the film or game the record is from.
  final bool hasNamedOrigin;

  /// Whether the record is from the song's folder or from another name in its title.
  final bool isFromFolder;

  /// Whether the name alone can be enough: it is long, and no artist says otherwise.
  final bool hasRareName;

  /// Cover singers write 'Song (From "Film")', often in another language; the film's own album
  /// has only "Song".
  final bool isLikelyCover;
}

/// [record] with what speaks for it, or null when it is another version (an instrumental, another
/// language). [tagged] holds the names in the artist tag.
_Candidate? _judge(
  LrclibRecord record,
  TitleParts title,
  Set<String> tagged,
  String? folder,
  double songSec,
  LyricsTitlesConfig config,
) {
  final read = splitTitle(record.trackName, config);
  if (read.isInstrumental && !record.isInstrumental) return null;
  if (!_sameLanguages(read.languageVersions, title.languageVersions)) return null;
  final recordSec = record.durationSec;
  final artists = artistNames(record.artistName, config);
  final songs = _songNames(read, artists, config);
  final origins = {
    nameKey(record.albumName),
    for (final part in read.contexts) ...part.names,
  };
  final song = [...title.names, ?title.otherSpelling]
      .where((part) => _isSameSong(part.names, songs))
      .firstOrNull;
  return _Candidate(
    record: record,
    artists: artists,
    gapSec: recordSec == null || songSec <= 0 ? null : (recordSec - songSec).abs(),
    hasNamedArtist: _namesBoth(title, tagged, songs, artists, config),
    hasNamedOrigin: _namesOrigin(title, songs, origins, config),
    isFromFolder: song != null && _isFrom({...origins, ...artists}, title, song, folder, config),
    hasRareName: song != null && _isRareName(title, song, tagged, artists, config),
    isLikelyCover: read.contexts.isNotEmpty,
  );
}

/// Whether [origins], a record's album, film and artists, hold the song's [folder] or another
/// name in its title ("Film - Song" without a word that says "Film" is one).
bool _isFrom(
  Set<String> origins,
  TitleParts title,
  TitlePart song,
  String? folder,
  LyricsTitlesConfig config,
) {
  final places = {
    ?folder,
    for (final part in title.parts)
      if (part != song)
        ...part.names.where((name) => nameWeight(name, config) >= config.nameAloneMinWeight),
  };
  return origins.any((origin) => places.any((place) => hasWords(origin, place)));
}

/// Whether [song] is long enough to belong to few songs, and the title names nobody who could be
/// compared with the record's [artists].
bool _isRareName(
  TitleParts title,
  TitlePart song,
  Set<String> tagged,
  Set<String> artists,
  LyricsTitlesConfig config,
) {
  final otherSpelling = song == title.otherSpelling ? null : title.otherSpelling;
  final others = {
    ...tagged,
    if (song != title.otherSpelling)
      for (final part in title.names)
        if (part != song) ...part.names,
  };
  final weight = [song.text, ?otherSpelling?.text, ...title.languageWords]
      .map((text) => nameWeight(nameKey(text), config))
      .reduce((a, b) => a + b);
  return !_canCompare(others, artists) && weight >= config.nameAloneMinWeight;
}

bool _sameLanguages(Set<int> a, Set<int> b) => a.length == b.length && a.containsAll(b);

/// Whether a song and a record name the same song, spaces aside ("Velvet Comet", "VelvetComet").
bool _isSameSong(Set<String> names, Set<String> songs) => names.any(
  (name) => songs.any((song) => _withoutSpaces(name) == _withoutSpaces(song)),
);

/// The same with a small spelling mistake ("Paper Lantens"): one letter in every
/// [LyricsTitlesConfig.lettersPerTypo]. Only for a name whose artist is right too. Numbers must be
/// equal: "Part 1" is not "Part 2".
bool _isNearlySameSong(Set<String> names, Set<String> songs, LyricsTitlesConfig config) {
  if (_isSameSong(names, songs)) return true;
  for (final name in names.map(_withoutSpaces)) {
    for (final song in songs.map(_withoutSpaces)) {
      final allowed = min(name.length, song.length) ~/ config.lettersPerTypo;
      if (allowed == 0 || hasAsianLetters(name) || hasAsianLetters(song)) continue;
      if (name.replaceAll(_notDigit, '') != song.replaceAll(_notDigit, '')) continue;
      if (_editDistance(name, song) <= allowed) return true;
    }
  }
  return false;
}

String _withoutSpaces(String name) => name.replaceAll(' ', '');

final _notDigit = RegExp(r'\D');

/// How many letters to add, drop or change to get from [a] to [b].
int _editDistance(String a, String b) {
  var above = [for (var i = 0; i <= b.length; i++) i];
  for (var row = 1; row <= a.length; row++) {
    final current = [row];
    for (var column = 1; column <= b.length; column++) {
      final changed = above[column - 1] + (a[row - 1] == b[column - 1] ? 0 : 1);
      current.add([changed, above[column] + 1, current.last + 1].reduce(min));
    }
    above = current;
  }
  return above.last;
}

/// The names a record's title gives its song. Many records hold a whole video title
/// ("Artist - Song (Official Video)"): the artist is taken out of those. Two names left in two
/// scripts are two spellings ("告白 - Confession").
Set<String> _songNames(TitleParts read, Set<String> artists, LyricsTitlesConfig config) {
  final songs = read.names.length < 2
      ? [...read.names, ?read.otherSpelling]
      : [
          for (final part in read.names)
            if (!_fits(part.names, artists, config)) part,
        ];
  final isOneSong = songs.length == 1 ||
      read.names.length == 1 ||
      (songs.length == 2 &&
          hasAsianLetters(songs.first.text) != hasAsianLetters(songs.last.text));
  return {
    read.whole,
    if (isOneSong)
      for (final song in songs) ...song.names,
  };
}

/// Whether [title] names the song and, somewhere else, the artist.
bool _namesBoth(
  TitleParts title,
  Set<String> tagged,
  Set<String> songs,
  Set<String> artists,
  LyricsTitlesConfig config,
) {
  final places = [...title.parts, ...title.bracketed];
  for (final song in places.where((part) => _isNearlySameSong(part.names, songs, config))) {
    if (_fits(tagged, artists, config)) return true;
    if (places.any((other) => other != song && _fits(other.names, artists, config))) return true;
  }
  if (_fits(tagged, artists, config) && _isSameSong({title.whole}, songs)) return true;
  // A record with both names in its title and an uploader as its artist.
  if (title.names.any(
    (part) => tagged.any(
      (artist) => part.names.any((name) => _isSameSong({'$artist $name', '$name $artist'}, songs)),
    ),
  )) {
    return true;
  }
  // "Artist Song" without any separator. The song must end there: "Artist Song Two" is another.
  return title.names.any((part) {
    final whole = {for (final name in part.names) _withoutSpaces(name)};
    return artists.any(
      (artist) => songs.any((song) {
        final artistFirst = _withoutSpaces('$artist$song');
        final songFirst = _withoutSpaces('$song$artist');
        return whole.any((name) => name.endsWith(artistFirst) || name.startsWith(songFirst));
      }),
    );
  });
}

/// Whether [title] names the song and the film, game or series the record is from.
bool _namesOrigin(
  TitleParts title,
  Set<String> songs,
  Set<String> origins,
  LyricsTitlesConfig config,
) {
  if (!title.names.any((part) => _isSameSong(part.names, songs))) return false;
  return title.contexts.any(
    (context) => context.names.any(
      (name) =>
          nameWeight(name, config) >= config.partNameMinWeight &&
          origins.any((origin) => hasWords(origin, name)),
    ),
  );
}

/// Whether any of [names] and [artists] are written in the same script. When not, they may be one
/// artist.
bool _canCompare(Set<String> names, Set<String> artists) => names.any(
  (name) => artists.any((artist) => hasAsianLetters(name) == hasAsianLetters(artist)),
);

/// Whether one of [names] and one of [artists] are the same artist: the same words in any order
/// ("Kenshi Yonezu"), or one inside the other ("Queen" in "Queen Official").
bool _fits(Set<String> names, Set<String> artists, LyricsTitlesConfig config) {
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

/// Lyrics first, then usable times, then word times, then the closer length, then the lower id
/// (so the pick never changes between runs).
TitleMatch _best(List<_Candidate> candidates, int maxTimedGapSec) {
  bool timesFit(_Candidate c) => (c.gapSec ?? double.infinity) <= maxTimedGapSec;
  int rank(_Candidate c) {
    if (!c.record.hasLyrics) return 0;
    if (!timesFit(c)) return 1;
    if (!c.record.hasSyncedLyrics) return 2;
    return c.record.hasWordSyncedLyrics ? 4 : 3;
  }

  final best = candidates.reduce((a, b) {
    for (final order in [
      rank(b) - rank(a),
      (a.gapSec ?? 0).compareTo(b.gapSec ?? 0),
      a.record.id.compareTo(b.record.id),
    ]) {
      if (order != 0) return order < 0 ? a : b;
    }
    return a;
  });
  // Of two songs from one film with the same name, the instrumental of the same length is the
  // song, not the sung one of another length.
  final instrumental = candidates
      .where((candidate) => candidate.record.isInstrumental && timesFit(candidate))
      .firstOrNull;
  if (!best.hasNamedArtist && !timesFit(best) && instrumental != null) {
    return (record: instrumental.record, timesFit: true);
  }
  return (record: best.record, timesFit: timesFit(best));
}

/// Whether [candidates], records with the same song name, are one song: at least [minShare] (0 to
/// 1) of them have [best]'s artist or (covers) its words.
bool _agree(
  LrclibRecord best,
  List<_Candidate> candidates,
  double minShare,
  LyricsTitlesConfig config,
) {
  final artists = artistNames(best.artistName, config);
  final words = _lyricWords(best);
  var same = 0;
  for (final other in candidates) {
    if (_fits(other.artists, artists, config)) {
      same++;
      continue;
    }
    final otherWords = _lyricWords(other.record);
    final smaller = words.length < otherWords.length ? words.length : otherWords.length;
    if (smaller > 0 &&
        words.intersection(otherWords).length >= smaller * config.sameWordsMinShare) {
      same++;
    }
  }
  return same >= candidates.length * minShare;
}

final _lrcTime = RegExp(r'\[[^\]]*\]|<[^>]*>');

Set<String> _lyricWords(LrclibRecord record) {
  final text = record.plainLyrics ?? record.syncedLyrics?.replaceAll(_lrcTime, ' ') ?? '';
  return nameKey(text).split(' ').toSet()..remove('');
}
