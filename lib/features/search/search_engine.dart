import 'package:flutter/foundation.dart';

import '../../core/format/artist_name.dart';
import '../../data/config/tuning.dart';
import '../../data/logic/fuzzy_search.dart';
import '../../data/logic/search.dart';
import '../../data/logic/search_fold.dart';

/// Pure search logic for the Search tab (spec §4.9, §6.6). It builds the docs the forgiving
/// search in lib/data (`fuzzy_search.dart`) matches, runs a query into the groups the page
/// shows, and turns matches into highlighted ranges.

/// A song as Search needs it.
@immutable
class SearchSong {
  const SearchSong({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.albumId,
    required this.durationMs,
    this.folder = '',
    this.mediaStoreId,
  });

  final int id;
  final String title;

  /// Empty when unknown.
  final String artist;
  final String album;
  final int albumId;
  final int durationMs;

  /// The song's folder below the top music folder ("Anime/OST"); searched at a lower weight.
  final String folder;

  /// For the cover; null when not known.
  final int? mediaStoreId;
}

/// The folder a song is searched by: its path below the top folder ("Music/Anime/OST/" →
/// "Anime/OST"), the same name Library › Folders shows.
String searchFolderOf(String relativePath) {
  final parts = relativePath.split('/').where((p) => p.isNotEmpty).toList();
  return parts.length <= 1 ? '' : parts.sublist(1).join('/');
}

/// One line of a song's lyrics, as Search looks through it.
@immutable
class SearchLyricLine {
  const SearchLyricLine({required this.songId, required this.text, this.startMs});

  final int songId;
  final String text;

  /// Where the line starts in the song; null when the lyrics have no times.
  final int? startMs;
}

/// What a Playlists-group result is (design tonal-search.js: Favourites, smart playlists, sound
/// mixes; the user's own playlists too).
enum SearchListKind { favourites, playlist, smartPlaylist, soundMix }

/// A playlist the box can find. [id] is null for Favourites; a sound mix's index or a smart
/// playlist's id as text otherwise.
@immutable
class SearchPlaylist {
  const SearchPlaylist({
    required this.id,
    required this.name,
    required this.songCount,
    this.kind = SearchListKind.playlist,
  });
  final Object? id;
  final String name;
  final int songCount;
  final SearchListKind kind;
}

/// Everything the index is built from.
class SearchSource {
  const SearchSource({required this.songs, required this.playlists, this.lyricLines = const []});

  final List<SearchSong> songs;

  /// Favourites first, then smart playlists and sound mixes (AI on), then the user's playlists.
  final List<SearchPlaylist> playlists;

  /// Lyric lines of the songs that have lyrics on the phone.
  final List<SearchLyricLine> lyricLines;
}

const String _keySeparator = '\u0000';

/// Item keys: a song's id, an artist's name, `albumId␀album`, a playlist's id (or
/// [favouritesKey], or `kind␀id` for smart playlists and sound mixes), and `kind␀label` for
/// labels.
const String favouritesKey = 'favourites';

String playlistKey(SearchPlaylist playlist) => switch (playlist.kind) {
  SearchListKind.favourites => favouritesKey,
  SearchListKind.playlist => '${playlist.id}',
  SearchListKind.smartPlaylist ||
  SearchListKind.soundMix => '${playlist.kind.name}$_keySeparator${playlist.id}',
};

/// The kind and id behind a Playlists-group key ([playlistKey]).
(SearchListKind, String) parsePlaylistKey(String key) {
  if (key == favouritesKey) return (SearchListKind.favourites, '');
  final at = key.indexOf(_keySeparator);
  if (at < 0) return (SearchListKind.playlist, key);
  return (SearchListKind.values.byName(key.substring(0, at)), key.substring(at + 1));
}

String albumKey(int albumId, String album) => '$albumId$_keySeparator$album';
int albumIdOfKey(String key) => int.parse(key.substring(0, key.indexOf(_keySeparator)));

/// Builds the docs: one per song (title, then artist, album and folder, so every word may
/// match in any of them), each artist and album once with its song count, the playlists, and
/// the labels.
List<SearchDoc> buildSearchDocs(SearchSource source) {
  final artistCounts = <String, int>{};
  // Albums group by name, as Library › Albums does (review R3-A03: one album's files can carry
  // different MediaStore album ids). The key keeps the first song's album id for the opener.
  final albums = <String, (String, int)>{};
  for (final song in source.songs) {
    final artist = song.artist.trim();
    // "Unknown Artist" and "<unknown>" are no artist (R1-B09): no artist result for them.
    if (!isUnknownArtist(artist)) {
      artistCounts[artist] = (artistCounts[artist] ?? 0) + 1;
    }
    final album = song.album.trim();
    if (album.isNotEmpty) {
      final (key, count) = albums[album] ?? (albumKey(song.albumId, album), 0);
      albums[album] = (key, count + 1);
    }
  }
  SearchDoc named(SearchKind kind, String key, String name, int count) => SearchDoc(
    kind: kind,
    key: key,
    count: count,
    fields: [SearchField(name, SearchFieldRole.main)],
  );
  return [
    for (final song in source.songs)
      SearchDoc(
        kind: SearchKind.song,
        key: '${song.id}',
        fields: [
          SearchField(song.title, SearchFieldRole.main),
          SearchField(song.artist, SearchFieldRole.other),
          SearchField(song.album, SearchFieldRole.other),
          SearchField(song.folder, SearchFieldRole.folder),
        ],
      ),
    for (final MapEntry(key: artist, value: count) in artistCounts.entries)
      named(SearchKind.artist, artist, artist, count),
    for (final MapEntry(key: album, value: (key, count)) in albums.entries)
      named(SearchKind.album, key, album, count),
    for (final playlist in source.playlists)
      named(SearchKind.playlist, playlistKey(playlist), playlist.name, playlist.songCount),
  ];
}

/// Song fields, in the order [buildSearchDocs] adds them.
const int songTitleField = 0;
const int songArtistField = 1;
const int songAlbumField = 2;

/// One doc per lyric line of a song in the library; the key is the line's position.
List<SearchDoc> buildLyricDocs(SearchSource source) {
  final songIds = {for (final song in source.songs) song.id};
  final lines = source.lyricLines;
  return [
    for (var i = 0; i < lines.length; i++)
      if (songIds.contains(lines[i].songId) && lines[i].text.trim().isNotEmpty)
        SearchDoc(
          kind: SearchKind.lyric,
          key: '$i',
          songId: lines[i].songId,
          startMs: lines[i].startMs,
          fields: [SearchField(lines[i].text, SearchFieldRole.main)],
        ),
  ];
}

/// The two indexes Search queries: everything but lyrics, and the lyric lines.
class SearchCatalog {
  SearchCatalog(SearchSource source, this.tuning)
    : main = FuzzySearchIndex(buildSearchDocs(source), tuning),
      lyrics = FuzzySearchIndex(buildLyricDocs(source), tuning);

  final SearchTuning tuning;
  final FuzzySearchIndex main;
  final FuzzySearchIndex lyrics;

  SearchResults search(SearchRequest request) {
    if (request.isLyrics) {
      final hits = lyrics.search(request.query, limit: tuning.maxLyricResults);
      return SearchResults(request, hits.isEmpty ? const {} : {SearchKind.lyric: hits});
    }
    return SearchResults(request, groupHits(main.search(request.query)));
  }
}

/// A query for the main results, or (typed later, after a pause) for lyric lines.
@immutable
class SearchRequest {
  const SearchRequest(this.query, {this.isLyrics = false});
  final String query;
  final bool isLyrics;

  @override
  bool operator ==(Object other) =>
      other is SearchRequest && other.query == query && other.isLyrics == isLyrics;

  @override
  int get hashCode => Object.hash(query, isLyrics);
}

class SearchResults {
  const SearchResults(this.request, this.groups);
  final SearchRequest request;

  /// Hits by group, in [groupOrder]; groups with no hits are left out.
  final Map<SearchKind, List<FuzzyHit>> groups;
}

/// The groups in the order the page shows them.
const List<SearchKind> groupOrder = [
  SearchKind.song,
  SearchKind.artist,
  SearchKind.album,
  SearchKind.playlist,
  SearchKind.label,
  SearchKind.lyric,
];

/// How many results a group shows before "See all" (spec §4.9).
int collapsedGroupSize(SearchTuning tuning, SearchKind kind) => switch (kind) {
  SearchKind.song => tuning.songsShown,
  SearchKind.artist => tuning.artistsShown,
  SearchKind.album => tuning.albumsShown,
  SearchKind.playlist => tuning.playlistsShown,
  SearchKind.label => tuning.labelsShown,
  SearchKind.lyric => tuning.lyricsShown,
};

/// Hits split into groups, in [groupOrder], best first within each.
Map<SearchKind, List<FuzzyHit>> groupHits(List<FuzzyHit> hits) {
  final groups = {for (final kind in groupOrder) kind: <FuzzyHit>[]};
  for (final hit in hits) {
    groups[hit.doc.kind]!.add(hit);
  }
  groups.removeWhere((_, items) => items.isEmpty);
  return groups;
}

/// [groups] keeping only songs (and lyric lines of songs) that [songFilter] allows.
Map<SearchKind, List<FuzzyHit>> filterSongHits(
  Map<SearchKind, List<FuzzyHit>> groups,
  bool Function(int songId) songFilter,
) {
  final filtered = {
    for (final MapEntry(key: kind, value: hits) in groups.entries)
      kind: switch (kind) {
        SearchKind.song => [
          for (final hit in hits)
            if (songFilter(int.parse(hit.doc.key))) hit,
        ],
        SearchKind.lyric => [
          for (final hit in hits)
            if (songFilter(hit.doc.songId!)) hit,
        ],
        _ => hits,
      },
  };
  filtered.removeWhere((_, hits) => hits.isEmpty);
  return filtered;
}

/// The words of [query] as the best result read them, when that needed a typo fix ("Showing
/// results for …", spec §4.9); else null.
String? fixedQueryOf(FuzzyHit? best, String query) {
  if (best == null || !best.usedTypo) return null;
  final words = searchWords(query);
  if (words.length != best.fixes.length) return null;
  return [for (var i = 0; i < words.length; i++) best.fixes[i] ?? words[i]].join(' ');
}

/// The matched letters of [hit] in field [field], as `(start, end)` UTF-16 ranges of that
/// field's original text, merged and in order.
List<(int, int)> matchRanges(FuzzyHit hit, int field) {
  final text = hit.doc.fields[field].text;
  final matches = [
    for (final match in hit.matches)
      if (match.field == field) match,
  ];
  if (matches.isEmpty) return const [];
  final folded = foldForMatching(text, withOffsets: true);
  final ranges = [for (final match in matches) folded.originalRange(match.start, match.end)]
    ..sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2));
  final merged = <(int, int)>[];
  for (final range in ranges) {
    if (merged.isNotEmpty && range.$1 <= merged.last.$2) {
      final last = merged.removeLast();
      merged.add((last.$1, range.$2 > last.$2 ? range.$2 : last.$2));
    } else {
      merged.add(range);
    }
  }
  return merged;
}

/// [ranges] moved [by] UTF-16 units, for a field shown inside a longer line.
List<(int, int)> shiftRanges(List<(int, int)> ranges, int by) => [
  for (final (start, end) in ranges) (start + by, end + by),
];
