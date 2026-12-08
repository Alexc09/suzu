import 'dart:math';

import 'lrclib_record.dart';
import 'lyrics_config.dart';
import 'title_parts.dart';

/// One `/api/search` request for a title.
typedef TitleSearch = Map<String, String>;

/// The searches worth sending for [title] with the [artist] tag (empty when there is none), best
/// first. `q` finds records that have every word somewhere (title, artist or album), so one search
/// covers "Artist - Song" and "Song - Artist".
List<TitleSearch> searchesFor(TitleParts title, {String artist = ''}) {
  final names = title.names;
  final contexts = title.contexts.toList();
  // With "japanese" for a Japanese version: LRCLIB sends few records, and without it they are all
  // the original.
  String joined(Iterable<TitlePart> parts) =>
      [...parts.map((part) => part.text), ...title.languageWords].join(' ');

  /// Every name in one script, where the title gives it ("IU(아이유) - LILAC(라일락)").
  String? inOneScript({required bool asian}) {
    final texts = [
      for (final part in names) part.half(asian: asian) ?? part.text,
    ];
    final others = [
      for (final part in title.bracketed)
        if (!part.isContext && hasAsianLetters(part.text) == asian) part.text,
    ];
    if (others.length == names.length) return others.join(' ');
    return names.any((part) => part.half(asian: asian) != null) ? texts.join(' ') : null;
  }

  final searches = <TitleSearch>[
    if (names.length == 1 && artist.isNotEmpty)
      {'track_name': names.single.text, 'artist_name': artist},
    if (names.length == 1 && artist.isEmpty && contexts.isEmpty)
      {'track_name': names.single.text},
    if (names.length == 1 && contexts.isNotEmpty) ...[
      {'q': '${names.single.text} ${contexts.first.names.last}'},
      {'track_name': names.single.text},
    ],
    // One word alone was searched as a title already.
    if (names.isNotEmpty && joined(names).contains(' ')) {'q': joined(names)},
    if (names.length > 2) {'q': joined(names.take(2))},
    for (final asian in [true, false])
      if (inOneScript(asian: asian) case final String text) {'q': text},
    if (names.length > 2) {'q': joined(names.skip(names.length - 2))},
    if (names.isEmpty) {'q': joined(title.parts)},
  ];
  return searches;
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
/// is none), or null. A wrong song's lyrics are worse
/// than none, so a record needs the song's exact name and one more thing:
/// - its artist is named in the title too (or in the song's artist tag), or its album is the film
///   or game the title names: then its length may differ by
///   [LyricsTitlesConfig.maxDurationDifferenceSec], without its times beyond [maxTimedGapSec];
/// - the title is only a song name, long enough to be rare, the length fits within
///   [maxTimedGapSec], and the records with that name have the same words.
TitleMatch? bestTitleMatch(
  List<LrclibRecord> records,
  TitleParts title, {
  required String artist,
  required int durationMs,
  required int maxTimedGapSec,
  required LyricsTitlesConfig config,
}) {
  final tagged = artistNames(artist, config);
  final songSec = durationMs / 1000;
  final named = <_Candidate>[];
  final sameName = <_Candidate>[];
  for (final record in records) {
    final read = splitTitle(record.trackName, config);
    if (read.isInstrumental && !record.isInstrumental) continue;
    if (!_sameLanguages(read.languageVersions, title.languageVersions)) continue;
    final recordSec = record.durationSec;
    final candidate = _Candidate(
      record: record,
      artists: artistNames(record.artistName, config),
      gapSec: recordSec == null || songSec <= 0 ? null : (recordSec - songSec).abs(),
    );
    final songs = _songNames(read, candidate.artists, config);
    if (_namesBoth(title, tagged, songs, candidate.artists, config) ||
        _namesAlbum(title, songs, record, read, config)) {
      named.add(candidate);
    }
    if (title.names.length == 1 && title.names.single.names.any(songs.contains)) {
      sameName.add(candidate);
    }
  }

  final usable = [
    for (final candidate in named)
      if ((candidate.gapSec ?? 0) <= config.maxDurationDifferenceSec) candidate,
  ];
  if (usable.isNotEmpty) return _best(usable, maxTimedGapSec);

  final isNameAlone = title.names.length == 1 && tagged.isEmpty;
  if (!isNameAlone ||
      nameWeight(nameKey(title.names.single.text), config) < config.nameAloneMinWeight) {
    return null;
  }
  final fitting = [
    for (final candidate in sameName)
      if ((candidate.gapSec ?? double.infinity) <= maxTimedGapSec) candidate,
  ];
  if (fitting.isEmpty) return null;
  // The artist most records name: a cover has the same words, but its own times.
  int recordsBySameArtist(_Candidate candidate) =>
      sameName.where((other) => _fits(other.artists, candidate.artists, config)).length;
  final most = fitting.map(recordsBySameArtist).reduce(max);
  final best = _best([
    for (final candidate in fitting)
      if (recordsBySameArtist(candidate) == most) candidate,
  ], maxTimedGapSec);
  return _agree(best.record, sameName, config) ? best : null;
}

class _Candidate {
  _Candidate({required this.record, required this.artists, required this.gapSec});
  final LrclibRecord record;
  final Set<String> artists;

  /// Null when a length is unknown.
  final double? gapSec;
}

bool _sameLanguages(Set<int> a, Set<int> b) => a.length == b.length && a.containsAll(b);

/// The names a record's title gives its song. Many records hold a whole video title
/// ("Artist - Song (Official Video)"): the artist is taken out of those.
Set<String> _songNames(TitleParts read, Set<String> artists, LyricsTitlesConfig config) {
  final songs = read.names.length < 2
      ? read.names
      : [
          for (final part in read.names)
            if (!_fits(part.names, artists, config)) part,
        ];
  return songs.length == 1 ? songs.single.names : const {};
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
  for (final song in places.where((part) => part.names.any(songs.contains))) {
    if (_fits(tagged, artists, config)) return true;
    if (places.any((other) => other != song && _fits(other.names, artists, config))) return true;
  }
  // "Artist Song" without any separator.
  if (title.names.length != 1) return false;
  final whole = {for (final name in title.names.single.names) name.replaceAll(' ', '')};
  return artists.any(
    (artist) => songs.any(
      (song) =>
          whole.contains('$artist$song'.replaceAll(' ', '')) ||
          whole.contains('$song$artist'.replaceAll(' ', '')),
    ),
  );
}

/// Whether [title] names the song and the film, game or series the record is from.
bool _namesAlbum(
  TitleParts title,
  Set<String> songs,
  LrclibRecord record,
  TitleParts read,
  LyricsTitlesConfig config,
) {
  if (!title.names.any((part) => part.names.any(songs.contains))) return false;
  final origins = {
    nameKey(record.albumName),
    for (final part in read.contexts) ...part.names,
  };
  return title.contexts.any(
    (context) => context.names.any(
      (name) =>
          nameWeight(name, config) >= config.partNameMinWeight &&
          origins.any((origin) => ' $origin '.contains(' $name ')),
    ),
  );
}

/// Whether one of [names] and one of [artists] are the same artist: the same words in any order
/// ("Kenshi Yonezu"), or one inside the other ("Queen" in "Queen Official").
bool _fits(Set<String> names, Set<String> artists, LyricsTitlesConfig config) {
  for (final name in names) {
    for (final artist in artists) {
      if (name == artist || _sortedWords(name) == _sortedWords(artist)) return true;
      final (shorter, longer) = name.length < artist.length ? (name, artist) : (artist, name);
      if (nameWeight(shorter, config) >= config.partNameMinWeight &&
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
  return (record: best.record, timesFit: timesFit(best));
}

/// Whether the records with the same song name are one song: nearly all have [best]'s artist or
/// (covers) its words.
bool _agree(LrclibRecord best, List<_Candidate> sameName, LyricsTitlesConfig config) {
  final artists = artistNames(best.artistName, config);
  final words = _lyricWords(best);
  var same = 0;
  for (final other in sameName) {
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
  return same >= sameName.length * config.nameAloneMinAgreement;
}

final _lrcTime = RegExp(r'\[[^\]]*\]|<[^>]*>');

Set<String> _lyricWords(LrclibRecord record) {
  final text = record.plainLyrics ?? record.syncedLyrics?.replaceAll(_lrcTime, ' ') ?? '';
  return nameKey(text).split(' ').toSet()..remove('');
}
