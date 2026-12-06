import 'package:flutter/foundation.dart';

import 'package:music_player/data/queries/library_song.dart';

import '../../core/format/artist_name.dart';
import 'song_sort.dart';

// The artist rule moved to core so shared widgets and Home use it too; kept for importers.
export '../../core/format/artist_name.dart' show isUnknownArtist, junkArtistTags;

/// Album tags that a downloader wrote instead of a real album (spec §4.4).
/// They count as "Unknown album". This list belongs in an editable file
/// (`assets/config/`); the screen report asks for that move.
const Set<String> junkAlbumTags = {'atoz downloader'};

bool isUnknownAlbum(String album) {
  final trimmed = album.trim();
  return trimmed.isEmpty || junkAlbumTags.contains(trimmed.toLowerCase());
}

/// One album, artist or folder with its songs.
@immutable
class SongGroup {
  const SongGroup({required this.name, required this.songIds, this.isUnknown = false});

  /// The album, artist or folder name; empty when [isUnknown].
  final String name;

  /// In list order (see each grouping function).
  final List<int> songIds;
  final bool isUnknown;

  int get songCount => songIds.length;

  @override
  bool operator ==(Object other) =>
      other is SongGroup &&
      other.name == name &&
      other.isUnknown == isUnknown &&
      listEquals(other.songIds, songIds);

  @override
  int get hashCode => Object.hash(name, isUnknown, Object.hashAll(songIds));
}

/// Albums: most songs first, then name; "Unknown album" last (spec §6.21).
/// Songs inside an album are in title order.
List<SongGroup> groupAlbums(List<LibrarySong> songs) =>
    _group(songs, nameOf: (s) => s.album.trim(), isUnknown: (s) => isUnknownAlbum(s.album));

/// Artists: most songs first, then name; "Unknown artist" last.
List<SongGroup> groupArtists(List<LibrarySong> songs) =>
    _group(songs, nameOf: (s) => s.artist.trim(), isUnknown: (s) => isUnknownArtist(s.artist));

/// Folders as a flat list, by path (spec §4.4 Folders tab). The name is the
/// path below the top folder ("Music/K-Pop/" → "K-Pop"); empty for songs
/// right in the top folder, which shows as "(Music root)".
List<SongGroup> groupFolders(List<LibrarySong> songs) {
  final byFolder = <String, List<LibrarySong>>{};
  for (final song in songs) {
    (byFolder[folderName(song.relativePath)] ??= []).add(song);
  }
  final names = byFolder.keys.toList()..sort((a, b) => compareSortText(sortText(a), sortText(b)));
  return [for (final name in names) SongGroup(name: name, songIds: _titleOrder(byFolder[name]!))];
}

/// "Music/Anime/OST/" → "Anime/OST"; "Music/" → "".
String folderName(String relativePath) {
  final parts = relativePath.split('/').where((p) => p.isNotEmpty).toList();
  return parts.length <= 1 ? '' : parts.sublist(1).join('/');
}

List<SongGroup> _group(
  List<LibrarySong> songs, {
  required String Function(LibrarySong) nameOf,
  required bool Function(LibrarySong) isUnknown,
}) {
  final known = <String, List<LibrarySong>>{};
  final unknown = <LibrarySong>[];
  for (final song in songs) {
    if (isUnknown(song)) {
      unknown.add(song);
    } else {
      (known[nameOf(song)] ??= []).add(song);
    }
  }
  final groups =
      [
        for (final entry in known.entries)
          SongGroup(name: entry.key, songIds: _titleOrder(entry.value)),
      ]..sort((a, b) {
        final byCount = b.songCount.compareTo(a.songCount);
        return byCount != 0 ? byCount : compareSortText(sortText(a.name), sortText(b.name));
      });
  if (unknown.isNotEmpty) {
    groups.add(SongGroup(name: '', songIds: _titleOrder(unknown), isUnknown: true));
  }
  return groups;
}

List<int> _titleOrder(List<LibrarySong> songs) => [
  for (final entry in sortSongs(songs, const SongSortChoice.initial()))
    if (entry is SongEntry) entry.song.id,
];
