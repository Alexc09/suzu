import 'package:flutter/foundation.dart';

import '../saved_tags/file_match_key.dart';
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
/// decomposed names). A song listed twice is added twice, as playlists
/// and backups keep it (user decision 2026-12-22).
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
      final exact = _byFullPath[_key(location.absolutePath)];
      if (exact != null && exact.length == 1) return exact.single.songId;
    }
    final segments = location.segments.map(fileMatchKey).toList();
    for (var start = 0; start <= segments.length - _minTrailingSegments; start++) {
      final candidates = _byTrailingPath[segments.sublist(start).join('/')];
      if (candidates == null) continue;
      // Longer runs found nothing, and shorter runs only add songs, so several here means
      // the path can't tell them apart: the file name and length decide below.
      if (candidates.length == 1) return candidates.single.songId;
      break;
    }
    return _byNameAndLength(segments.last, entry.durationSeconds, durationToleranceSeconds);
  }

  int? _byNameAndLength(String fileNameKey, int? durationSeconds, double toleranceSeconds) {
    final candidates = _byFileName[fileNameKey];
    if (candidates == null) return null;
    if (candidates.length == 1) return candidates.single.songId;
    if (durationSeconds == null) return null;
    final close = [
      for (final song in candidates)
        if ((song.durationMs / _msPerSecond - durationSeconds).abs() <= toleranceSeconds) song,
    ];
    return close.length == 1 ? close.single.songId : null;
  }
}
