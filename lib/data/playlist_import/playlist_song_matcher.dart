import 'package:flutter/foundation.dart';

import '../logic/file_match_key.dart';
import 'playlist_file_parser.dart';

/// The columns of a present song that matching needs.
@immutable
class ImportableSong {
  const ImportableSong({
    required this.songId,
    required this.path,
    required this.relativePath,
    required this.fileName,
    required this.durationMs,
  });

  final int songId;

  /// Full path, e.g. `/storage/emulated/0/Music/K-Pop/a.mp3`.
  final String path;

  /// Folder from the storage root, e.g. `Music/K-Pop/`.
  final String relativePath;
  final String fileName;
  final int durationMs;
}

/// What a playlist file found on this phone.
@immutable
class PlaylistMatch {
  const PlaylistMatch({required this.songIds, required this.missing});

  /// Songs found, in file order. A song that the file lists twice is here twice.
  final List<int> songIds;

  /// Lines with no song on this phone, in file order.
  final List<PlaylistFileEntry> missing;
}

/// Finds each line's song among [songs] (present songs only). Rules, in order:
/// 1. an absolute path equal to a song's full path;
/// 2. the longest run of trailing path segments (folder and file name at least) that equals
///    the end of a song's folder and file name, when exactly one song has it. This covers
///    "For a computer" exports (`../K-Pop/a.mp3`) and paths from another phone or a computer;
/// 3. the file name alone: the one song with that name, or among several the one song whose
///    length is within [durationToleranceSeconds] of the line's `#EXTINF` length.
/// Anything else is missing. Names compare without case, Latin accents or Unicode composition
/// ([fileMatchKey]; Dart has no Unicode normalisation, and files copied from a Mac keep
/// decomposed names); of several songs that are alike so ("カ.mp3" and "ガ.mp3"), one written
/// exactly like the line wins. A song listed twice is added twice, as playlists
/// and backups keep it.
PlaylistMatch matchPlaylistEntries(
  List<PlaylistFileEntry> entries,
  List<ImportableSong> songs, {
  required double durationToleranceSeconds,
}) {
  final index = _SongIndex(songs);
  final songIds = <int>[];
  final missing = <PlaylistFileEntry>[];
  for (final entry in entries) {
    final songId = index.find(entry, durationToleranceSeconds);
    if (songId == null) {
      missing.add(entry);
    } else {
      songIds.add(songId);
    }
  }
  return PlaylistMatch(songIds: songIds, missing: missing);
}

/// The shortest trailing run rule 2 accepts: a folder and the file name.
const int _minTrailingSegments = 2;

const int _msPerSecond = 1000;

class _SongIndex {
  _SongIndex(List<ImportableSong> songs) {
    for (final song in songs) {
      _byFullPath.putIfAbsent(_key(song.path), () => []).add(song);
      final segments = [
        ...song.relativePath.split('/').where((s) => s.isNotEmpty),
        song.fileName,
      ].map(fileMatchKey).toList();
      for (var start = 0; start <= segments.length - _minTrailingSegments; start++) {
        _byTrailingPath.putIfAbsent(segments.sublist(start).join('/'), () => []).add(song);
      }
      _byFileName.putIfAbsent(fileMatchKey(song.fileName), () => []).add(song);
    }
  }

  final Map<String, List<ImportableSong>> _byFullPath = {};
  final Map<String, List<ImportableSong>> _byTrailingPath = {};
  final Map<String, List<ImportableSong>> _byFileName = {};

  static String _key(String path) => fileMatchKey(path.replaceAll('\\', '/'));

  int? find(PlaylistFileEntry entry, double durationToleranceSeconds) {
    final location = playlistLocationOf(entry.location);
    if (location == null) return null;
    if (location.isAbsolute) {
      final path = location.absolutePath.replaceAll('\\', '/');
      final alike = _exactFirst(_byFullPath[_key(path)], (song) => song.path == path);
      if (alike.length == 1) return alike.single.songId;
    }
    final segments = location.segments.map(fileMatchKey).toList();
    for (var start = 0; start <= segments.length - _minTrailingSegments; start++) {
      final end = '/${location.segments.sublist(start).join('/')}';
      final candidates = _exactFirst(
        _byTrailingPath[segments.sublist(start).join('/')],
        (song) => song.path.endsWith(end),
      );
      if (candidates.isEmpty) continue;
      // Longer runs found nothing, and shorter runs only add songs, so several here means
      // the path can't tell them apart: the file name and length decide below.
      if (candidates.length == 1) return candidates.single.songId;
      break;
    }
    return _byNameAndLength(
      location.segments.last,
      entry.durationSeconds,
      durationToleranceSeconds,
    );
  }

  /// Those of [songs] that are written exactly so; all of them when none is.
  static List<ImportableSong> _exactFirst(
    List<ImportableSong>? songs,
    bool Function(ImportableSong song) isExact,
  ) {
    if (songs == null || songs.length == 1) return songs ?? const [];
    final exact = songs.where(isExact).toList();
    return exact.isEmpty ? songs : exact;
  }

  int? _byNameAndLength(String fileName, int? durationSeconds, double toleranceSeconds) {
    final candidates = _exactFirst(
      _byFileName[fileMatchKey(fileName)],
      (song) => song.fileName == fileName,
    );
    if (candidates.length == 1) return candidates.single.songId;
    if (durationSeconds == null) return null;
    final close = [
      for (final song in candidates)
        if ((song.durationMs / _msPerSecond - durationSeconds).abs() <= toleranceSeconds) song,
    ];
    return close.length == 1 ? close.single.songId : null;
  }
}
