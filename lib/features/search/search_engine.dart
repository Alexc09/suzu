import 'package:flutter/foundation.dart';

import '../../data/database/enums.dart';
import '../../data/logic/labels.dart';
import '../../data/logic/search.dart';
import '../../data/logic/text_fold.dart';

/// Pure search logic for the Search tab (spec §4.9; one rule everywhere, decision §0: word-start
/// matches first, then inside a word, then by count; accents folded). It builds the items the
/// shared `SearchIndex` in lib/data matches, and turns hits into the groups the page shows.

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
  });

  final int id;
  final String title;

  /// Empty when unknown.
  final String artist;
  final String album;
  final int albumId;
  final int durationMs;
}

/// A playlist the box can find. [id] is null for Favourites.
@immutable
class SearchPlaylist {
  const SearchPlaylist({
    required this.id,
    required this.name,
    required this.songCount,
  });
  final int? id;
  final String name;
  final int songCount;
}

/// Everything the index is built from.
class SearchSource {
  const SearchSource({
    required this.songs,
    required this.playlists,
    this.labels,
  });

  final List<SearchSong> songs;

  /// Favourites first, then the user's playlists.
  final List<SearchPlaylist> playlists;

  /// Style and language labels with the user's fixes applied; null when the AI parts are off
  /// or nothing is analysed.
  final List<LabelCount>? labels;
}

const String _keySeparator = '\u0000';

/// Item keys: a song's id, an artist's name, `albumId␀album`, a playlist's id (or
/// [favouritesKey]), and `kind␀label` for labels.
const String favouritesKey = 'favourites';

String albumKey(int albumId, String album) => '$albumId$_keySeparator$album';
String labelKey(LabelKind kind, String label) =>
    '${kind.name}$_keySeparator$label';

int albumIdOfKey(String key) =>
    int.parse(key.substring(0, key.indexOf(_keySeparator)));

(LabelKind, String) parseLabelKey(String key) {
  final at = key.indexOf(_keySeparator);
  return (LabelKind.values.byName(key.substring(0, at)), key.substring(at + 1));
}

/// Builds the items: one per song (its text is title, artist and album, so every word may
/// match in any of them), each artist and album once with its song count, the playlists, and
/// the labels.
List<SearchItem> buildSearchItems(SearchSource source) {
  final artistCounts = <String, int>{};
  final albums = <String, (String, int)>{};
  for (final song in source.songs) {
    final artist = song.artist.trim();
    if (artist.isNotEmpty) {
      artistCounts[artist] = (artistCounts[artist] ?? 0) + 1;
    }
    final album = song.album.trim();
    if (album.isNotEmpty) {
      final key = albumKey(song.albumId, album);
      final (_, count) = albums[key] ?? (album, 0);
      albums[key] = (album, count + 1);
    }
  }
  return [
    for (final song in source.songs)
      SearchItem(
        kind: SearchKind.song,
        key: '${song.id}',
        text: [
          song.title,
          song.artist,
          song.album,
        ].where((t) => t.trim().isNotEmpty).join(' '),
      ),
    for (final MapEntry(key: artist, value: count) in artistCounts.entries)
      SearchItem(
        kind: SearchKind.artist,
        key: artist,
        text: artist,
        count: count,
      ),
    for (final MapEntry(:key, value: (album, count)) in albums.entries)
      SearchItem(kind: SearchKind.album, key: key, text: album, count: count),
    for (final playlist in source.playlists)
      SearchItem(
        kind: SearchKind.playlist,
        key: playlist.id?.toString() ?? favouritesKey,
        text: playlist.name,
        count: playlist.songCount,
      ),
    for (final label in source.labels ?? const <LabelCount>[])
      SearchItem(
        kind: SearchKind.label,
        key: labelKey(label.kind, label.label),
        text: labelDisplayName(label.kind, label.label),
        count: label.songCount,
      ),
  ];
}

/// The folded words of [query] (the same split `SearchIndex.search` uses).
List<String> queryWords(String query) => foldForSearch(
  query,
).split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();

/// Where [query]'s words appear in [text], as `(start, end)` UTF-16 ranges in the original
/// text, merged and in order, for highlighting the matched letters.
List<(int, int)> matchRanges(String text, String query) {
  final words = queryWords(query);
  if (words.isEmpty || text.isEmpty) return const [];
  // Fold one character at a time, remembering where each folded unit came from, because
  // folding can change lengths ("ß" → "ss").
  final folded = StringBuffer();
  final startOf = <int>[];
  final endOf = <int>[];
  var at = 0;
  for (final rune in text.runes) {
    final character = String.fromCharCode(rune);
    final foldedCharacter = foldForSearch(character);
    for (var i = 0; i < foldedCharacter.length; i++) {
      startOf.add(at);
      endOf.add(at + character.length);
    }
    folded.write(foldedCharacter);
    at += character.length;
  }
  final haystack = folded.toString();
  final ranges = <(int, int)>[];
  for (final word in words) {
    for (
      var i = haystack.indexOf(word);
      i >= 0;
      i = haystack.indexOf(word, i + 1)
    ) {
      ranges.add((startOf[i], endOf[i + word.length - 1]));
    }
  }
  ranges.sort(
    (a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2),
  );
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

/// True when the album holds a word the title does not, so the row shows "Artist · Album".
bool albumMatched(SearchSong song, String query) {
  final album = foldForSearch(song.album);
  final title = foldForSearch(song.title);
  return queryWords(query).any((w) => album.contains(w) && !title.contains(w));
}

/// How many results each group shows before "See all" (spec §4.9).
const Map<SearchKind, int> collapsedGroupSizes = {
  SearchKind.song: 4,
  SearchKind.artist: 3,
  SearchKind.album: 3,
  SearchKind.playlist: 3,
  SearchKind.label: 3,
};

/// The groups in the order the page shows them.
const List<SearchKind> groupOrder = [
  SearchKind.song,
  SearchKind.artist,
  SearchKind.album,
  SearchKind.playlist,
  SearchKind.label,
];

/// Hits split into groups, in [groupOrder]. Songs are kept only if [songFilter] allows them.
Map<SearchKind, List<SearchItem>> groupHits(
  List<SearchHit> hits, {
  bool Function(int songId)? songFilter,
}) {
  final groups = {for (final kind in groupOrder) kind: <SearchItem>[]};
  for (final hit in hits) {
    final item = hit.item;
    if (item.kind == SearchKind.song &&
        songFilter != null &&
        !songFilter(int.parse(item.key))) {
      continue;
    }
    groups[item.kind]!.add(item);
  }
  groups.removeWhere((_, items) => items.isEmpty);
  return groups;
}
