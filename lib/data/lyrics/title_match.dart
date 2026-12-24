import 'dart:math';

import 'package:flutter/foundation.dart';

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
/// its words are right but its times are not. [isByNameAlone]: no artist, film or folder speaks for
/// it.
typedef TitleMatch = ({LrclibRecord record, bool timesFit, bool isByNameAlone});

/// The record in [records] that is the song in [title] (with the [artist] tag, empty when there
/// is none), or null. A wrong song's lyrics are worse than none, so a record needs the song's name
/// and one more thing:
/// - its artist is named in the title too (or in the song's artist tag), or its album is the film
///   or game the title names: then its length may differ by
///   [LyricsTitlesConfig.maxDurationDifferenceSec], without its times beyond [maxTimedGapSec];
/// - its length fits within [maxTimedGapSec], and its album, artist or film is the song's
///   [folder] (a [folderKey]);
/// - its length fits, the records with that name have the same words, the name is long enough to
///   be rare, and no artist is named;
/// - the same within [LyricsTitlesConfig.closeLengthSec] for a short name with
///   [LyricsTitlesConfig.closeLengthMinRecords] records of one song, or for an Asian name whose
///   artist is named in another script than the record's ("Hanako" and "花子" may be one).
///
/// When the artist tag names somebody else, the film and the folder count for nothing either.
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
  TitleMatch bestOf(List<_Candidate> some) {
    final best = _best(some, maxTimedGapSec);
    return (
      record: inOriginalScript(best.record, records, config),
      timesFit: best.timesFit,
      isByNameAlone: false,
    );
  }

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
    return bestOf(fitting(originals).isEmpty ? named : originals);
  }

  bool agree(LrclibRecord best, List<_Candidate> some, double minShare) =>
      _agreeing(best, some, config) >= some.length * minShare;

  final inFolder = fitting(candidates.where((candidate) => candidate.isFromFolder));
  if (inFolder.isNotEmpty) {
    final best = bestOf(inFolder);
    if (agree(best.record, inFolder, config.sameLengthMinAgreement)) return best;
  }

  return _bestByNameAlone(candidates, records, maxTimedGapSec, config);
}

/// The record that only its name and length speak for; see [bestTitleMatch].
TitleMatch? _bestByNameAlone(
  List<_Candidate> candidates,
  List<LrclibRecord> records,
  int maxTimedGapSec,
  LyricsTitlesConfig config,
) {
  final sameName = candidates.where((candidate) => candidate.naming != null).toList();

  TitleMatch? bestOf(
    bool Function(_Candidate) isAllowed, {
    required num maxGapSec,
    required int minRecords,
    required double minShare,
  }) {
    bool isWithin(_Candidate candidate, num gapSec) =>
        (candidate.gapSec ?? double.infinity) <= gapSec;
    final allowed = sameName.where(isAllowed).toList();
    final fitting = allowed.where((candidate) => isWithin(candidate, maxGapSec)).toList();
    if (fitting.isEmpty) return null;
    // The artist most records name: a cover has the same words, but its own times.
    int recordsBySameArtist(_Candidate candidate) =>
        allowed.where((other) => isSameArtist(other.artists, candidate.artists, config)).length;
    final most = fitting.map(recordsBySameArtist).reduce(max);
    final best = inOriginalScript(
      _best([
        for (final candidate in fitting)
          if (recordsBySameArtist(candidate) == most) candidate,
      ], maxTimedGapSec).record,
      records,
      config,
    );
    final sameLength = sameName.where((other) => isWithin(other, maxTimedGapSec)).toList();
    final isRight =
        _agreeing(best, fitting, config) >= minRecords &&
        _agreeing(best, sameName, config) >= sameName.length * minShare &&
        _agreeing(best, sameLength, config) >= sameLength.length * config.sameLengthMinAgreement;
    return isRight ? (record: best, timesFit: true, isByNameAlone: true) : null;
  }

  return bestOf(
        (candidate) => candidate.naming == _Naming.nobody && candidate.hasRareName,
        maxGapSec: maxTimedGapSec,
        minRecords: 1,
        minShare: config.nameAloneMinAgreement,
      ) ??
      bestOf(
        (candidate) => candidate.naming == _Naming.nobody,
        maxGapSec: config.closeLengthSec,
        minRecords: config.closeLengthMinRecords,
        minShare: 0,
      ) ??
      bestOf(
        (candidate) => candidate.naming == _Naming.otherScript && candidate.hasRareName,
        maxGapSec: config.closeLengthSec,
        minRecords: 1,
        minShare: config.nameAloneMinAgreement,
      );
}

/// Whom a title or artist tag names for a record with the song's name.
enum _Naming {
  nobody,

  /// Somebody in another script than the record's artist: they may be one ("Hanako", "花子").
  otherScript,
  somebodyElse,
}

/// Whether the title of [record] names the song in [title], in the same version. The one title check
/// for songs with and without an artist tag.
bool hasSameTitle(LrclibRecord record, TitleParts title, LyricsTitlesConfig config) =>
    _isSameVersion(record, splitTitle(record.trackName, config), title) &&
    _namesSong(title, songNamesOf(record, config));

/// What speaks for a record being the song in a title; see [bestTitleMatch].
class _Candidate {
  const _Candidate({
    required this.record,
    required this.artists,
    required this.gapSec,
    required this.hasNamedArtist,
    required this.hasNamedOrigin,
    required this.isFromFolder,
    required this.naming,
    required this.hasRareName,
    required this.hasPlainName,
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

  /// Null when the record's song has another name.
  final _Naming? naming;

  /// Whether the song's name is long enough to belong to few songs.
  final bool hasRareName;

  /// Whether the record has only the song's name, without a version or a film.
  final bool hasPlainName;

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
  if (!_isSameVersion(record, read, title)) return null;
  final recordSec = record.durationSec;
  final artists = artistNames(record.artistName, config);
  final songs = songNamesOf(record, config);
  final origins = {
    nameKey(record.albumName),
    for (final part in read.contexts) ...part.names,
  };
  final song = [...title.names, ?title.otherSpelling]
      .where((part) => isSameSong(part.names, songs))
      .firstOrNull;
  // Another singer's song of the same name, also when it is on an album of the same name.
  final isByAnother = tagged.isNotEmpty &&
      canCompareArtists(tagged, artists) &&
      !isSameArtist(tagged, artists, config);
  final others = [
    if (tagged.isNotEmpty) tagged,
    if (song != title.otherSpelling)
      for (final part in title.names)
        if (part != song) part.names,
  ];
  final naming = others.isEmpty
      ? _Naming.nobody
      : hasAsianLetters(record.trackName) &&
            !others.any((names) => canCompareArtists(names, artists))
      ? _Naming.otherScript
      : _Naming.somebodyElse;
  return _Candidate(
    record: record,
    artists: artists,
    gapSec: recordSec == null || songSec <= 0 ? null : (recordSec - songSec).abs(),
    hasNamedArtist: _namesBoth(title, tagged, songs, artists, config),
    hasNamedOrigin: !isByAnother && _namesOrigin(title, songs, origins, config),
    isFromFolder: !isByAnother &&
        song != null &&
        _isFrom({...origins, ...artists}, title, song, folder, config),
    naming: song == null ? null : naming,
    hasRareName: song != null && _isRareName(title, song, config),
    hasPlainName: song != null && song.names.contains(nameKey(record.trackName)),
    isLikelyCover: read.contexts.isNotEmpty,
  );
}

/// Whether [origins], a record's album, film and artists, hold the song's [folder] or another
/// name in its title ("Film - Song" without a word that says "Film" is one). An album named after
/// its song says nothing more than the song does.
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
  places.removeAll(song.names);
  return origins.any((origin) => places.any((place) => hasWords(origin, place)));
}

/// Whether [song] is long enough to belong to few songs.
bool _isRareName(TitleParts title, TitlePart song, LyricsTitlesConfig config) {
  final otherSpelling = song == title.otherSpelling ? null : title.otherSpelling;
  final weight = [song.text, ?otherSpelling?.text, ...title.languageWords]
      .map((text) => nameWeight(nameKey(text), config))
      .reduce((a, b) => a + b);
  return weight >= config.nameAloneMinWeight;
}

/// False when [record], with its title [read], has no singing or another language.
bool _isSameVersion(LrclibRecord record, TitleParts read, TitleParts title) =>
    (!read.isInstrumental || record.isInstrumental) &&
    setEquals(read.languageVersions, title.languageVersions);

/// Whether a song and a record name the same song, spaces aside ("Velvet Comet", "VelvetComet").
bool isSameSong(Set<String> names, Set<String> songs) => names.any(
  (name) => songs.any((song) => _withoutSpaces(name) == _withoutSpaces(song)),
);

String _withoutSpaces(String name) => name.replaceAll(' ', '');

/// The names [record]'s title gives its song. Many records hold a whole video title
/// ("Artist - Song (Official Video)"): the artist is taken out of those. Two names left in two
/// scripts are two spellings ("告白 - Confession").
Set<String> songNamesOf(LrclibRecord record, LyricsTitlesConfig config) {
  final read = splitTitle(record.trackName, config);
  final artists = artistNames(record.artistName, config);
  var songs = read.names.length < 2
      ? [...read.names, ?read.otherSpelling]
      : [
          for (final part in read.names)
            if (!isSameArtist(part.names, artists, config)) part,
        ];
  // "Song - Remastered 2011", but "Artist - Live" is a song too.
  final withoutNoise = [
    for (final part in songs)
      if (!isNoise(part.text, config)) part,
  ];
  if (withoutNoise.isNotEmpty) songs = withoutNoise;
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

/// Whether one of the names in [title], or all of it, is one of [songs].
bool _namesSong(TitleParts title, Set<String> songs) =>
    isSameSong({title.whole}, songs) ||
    [...title.parts, ...title.bracketed].any((part) => isSameSong(part.names, songs));

/// Whether [title] names the song and, somewhere else, the artist.
bool _namesBoth(
  TitleParts title,
  Set<String> tagged,
  Set<String> songs,
  Set<String> artists,
  LyricsTitlesConfig config,
) {
  if (isSameArtist(tagged, artists, config) && _namesSong(title, songs)) return true;
  final places = [...title.parts, ...title.bracketed];
  for (final song in places.where((part) => isSameSong(part.names, songs))) {
    if (places.any((other) => other != song && isSameArtist(other.names, artists, config))) return true;
  }
  // A record with both names in its title and an uploader as its artist.
  if (title.names.any(
    (part) => tagged.any(
      (artist) => part.names.any((name) => isSameSong({'$artist $name', '$name $artist'}, songs)),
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
  if (!title.names.any((part) => isSameSong(part.names, songs))) return false;
  return title.contexts.any(
    (context) => context.names.any(
      (name) =>
          nameWeight(name, config) >= config.originNameMinWeight &&
          origins.any((origin) => hasWords(origin, name)),
    ),
  );
}

/// Lyrics first, then usable times, then word times. Lengths within [_sameLengthSec] of the closest
/// are equal: of those a record with just the song's name ("Song", not "Song (Piano ver)") is
/// first, then the closer length, then the lower id (so the pick never changes between runs).
TitleMatch _best(List<_Candidate> candidates, int maxTimedGapSec) {
  bool timesFit(_Candidate c) => (c.gapSec ?? double.infinity) <= maxTimedGapSec;
  int rank(_Candidate c) {
    if (!c.record.hasLyrics) return 0;
    if (!timesFit(c)) return 1;
    if (!c.record.hasSyncedLyrics) return 2;
    return c.record.hasWordSyncedLyrics ? 4 : 3;
  }

  final topRank = candidates.map(rank).reduce(max);
  final top = candidates.where((candidate) => rank(candidate) == topRank);
  final smallestGapSec = top.map((candidate) => candidate.gapSec ?? 0).reduce(min);
  final best = top
      .where((candidate) => (candidate.gapSec ?? 0) <= smallestGapSec + _sameLengthSec)
      .reduce((a, b) {
        for (final order in [
          (a.hasPlainName ? 0 : 1) - (b.hasPlainName ? 0 : 1),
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
    return (record: instrumental.record, timesFit: true, isByNameAlone: false);
  }
  return (record: best.record, timesFit: timesFit(best), isByNameAlone: false);
}

/// Records of one recording differ this much in length.
const double _sameLengthSec = 1;

/// [best], or the record of the same song and length in [records] that has its words in Asian
/// letters when [best] has them only in Latin ones ("Fune" for "舟").
LrclibRecord inOriginalScript(
  LrclibRecord best,
  List<LrclibRecord> records,
  LyricsTitlesConfig config,
) {
  final bestSec = best.durationSec;
  if (bestSec == null || !best.hasLyrics || hasAsianLetters(_lyricText(best))) return best;
  final artists = artistNames(best.artistName, config);
  return records
          .where(
            (other) =>
                nameKey(other.trackName) == nameKey(best.trackName) &&
                ((other.durationSec ?? double.infinity) - bestSec).abs() <= _sameLengthSec &&
                (other.hasSyncedLyrics || !best.hasSyncedLyrics) &&
                isSameArtist(artistNames(other.artistName, config), artists, config) &&
                _isMostlyAsian(_lyricText(other)),
          )
          .firstOrNull ??
      best;
}

bool _isMostlyAsian(String text) {
  final words = nameKey(text).split(' ');
  return words.where(hasAsianLetters).length * 2 > words.length;
}

/// How many of [candidates], records with the same song name, are the same song as [best]: they
/// have its artist or (covers) its words.
int _agreeing(LrclibRecord best, List<_Candidate> candidates, LyricsTitlesConfig config) {
  final artists = artistNames(best.artistName, config);
  final words = _lyricWords(best);
  bool hasSameWords(LrclibRecord other) {
    final otherWords = _lyricWords(other);
    final smaller = min(words.length, otherWords.length);
    return smaller > 0 &&
        words.intersection(otherWords).length >= smaller * config.sameWordsMinShare;
  }

  return candidates
      .where(
        (other) =>
            isSameArtist(other.artists, artists, config) || hasSameWords(other.record),
      )
      .length;
}

final _lrcTime = RegExp(r'\[[^\[\]]*\]|<[^<>]*>');

String _lyricText(LrclibRecord record) =>
    record.plainLyrics ?? record.syncedLyrics?.replaceAll(_lrcTime, ' ') ?? '';

Set<String> _lyricWords(LrclibRecord record) =>
    nameKey(_lyricText(record)).split(' ').toSet()..remove('');
