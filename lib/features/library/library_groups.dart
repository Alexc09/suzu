import 'package:flutter/foundation.dart';

import 'package:music_player/data/queries/library_song.dart';

import '../../core/format/album_name.dart';
import '../../core/format/artist_name.dart';
import '../../core/format/folder_name.dart';
import '../../data/logic/song_sort.dart';
import '../../data/logic/sort_text.dart';

// The artist rule moved to core so shared widgets and Home use it too; kept for importers.
export '../../core/format/artist_name.dart' show isUnknownArtist, junkArtistTags;
export '../../core/format/album_name.dart' show isUnknownAlbum;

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
/// Songs inside an album are in track order, those without a number last; "Unknown album" is in title
/// order.
List<SongGroup> groupAlbums(List<LibrarySong> songs) => _group(
  songs,
  nameOf: (s) => s.album.trim(),
  isUnknown: (s) => isUnknownAlbum(s.album),
  songOrder: const SongSortChoice(SongSortKey.album, SortDirection.ascending),
);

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
  return [for (final name in names) SongGroup(name: name, songIds: titleOrder(byFolder[name]!))];
}

List<SongGroup> _group(
  List<LibrarySong> songs, {
  required String Function(LibrarySong) nameOf,
  required bool Function(LibrarySong) isUnknown,
  SongSortChoice songOrder = _byTitle,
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
          SongGroup(name: entry.key, songIds: _sorted(entry.value, songOrder)),
      ]..sort((a, b) {
        final byCount = b.songCount.compareTo(a.songCount);
        return byCount != 0 ? byCount : compareSortText(sortText(a.name), sortText(b.name));
      });
  if (unknown.isNotEmpty) {
    groups.add(SongGroup(name: '', songIds: titleOrder(unknown), isUnknown: true));
  }
  return groups;
}

const SongSortChoice _byTitle = SongSortChoice.initial();

/// The ids of [songs] by title, as in an artist or a folder.
List<int> titleOrder(List<LibrarySong> songs) => _sorted(songs, _byTitle);

List<int> _sorted(List<LibrarySong> songs, SongSortChoice order) => [
  for (final entry in sortSongs(songs, order))
    if (entry is SongEntry) entry.song.id,
];
