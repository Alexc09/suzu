import '../saved_tags/file_match_key.dart';
import 'backup_document.dart';

/// A song on this phone, with the columns matching needs.
class MatchableSong {
  const MatchableSong({
    required this.id,
    required this.path,
    required this.relativePath,
    required this.fileName,
    required this.title,
    required this.artist,
    required this.durationMs,
    this.isMissing = false,
  });

  final int id;
  final String path;
  final String relativePath;
  final String fileName;
  final String title;
  final String artist;
  final int durationMs;

  /// The file was not found by the last scan; its row is kept.
  final bool isMissing;
}

/// How a backup's song was found on this phone.
enum SongMatchKind {
  /// The same full path.
  path,

  /// The same folder (from the storage root) and file name: another storage volume or SD card.
  folderAndFileName,

  /// The same title and artist, and a length within the tolerance: the file moved or was renamed.
  titleArtistLength,
}

class BackupSongMatch {
  const BackupSongMatch({required this.songIds, required this.kinds});

  /// This phone's song id for each of the backup's songs, in the backup's order; null when not
  /// found.
  final List<int?> songIds;

  /// How each was found; null when not found.
  final List<SongMatchKind?> kinds;

  int countOf(SongMatchKind kind) => kinds.where((k) => k == kind).length;
}

/// Finds each backup song on this phone: by path, then folder and file name, then title, artist
/// and length (within [durationToleranceSeconds]). Names compare loosely ([fileMatchKey]: case,
/// accents, Unicode composition). A step that finds several songs takes the one whose file is
/// present if exactly one is; otherwise the next step is tried.
///
/// With [isPresentFirst] every step is tried for songs that are present before any row of a missing
/// file is taken: a file that moved has a missing row at its old path and a new row elsewhere. Undo
/// leaves it off, to get the same rows back. With [isLengthAlwaysChecked] the length must fit in the
/// first two steps too. Pure: runs in a background isolate for big libraries.
BackupSongMatch matchBackupSongs(
  List<BackupSongKey> keys,
  List<MatchableSong> songs, {
  required double durationToleranceSeconds,
  bool isPresentFirst = false,
  bool isLengthAlwaysChecked = false,
}) {
  final byPath = <String, List<MatchableSong>>{};
  final byFolderAndName = <String, List<MatchableSong>>{};
  final byTitleArtist = <String, List<MatchableSong>>{};
  for (final song in songs) {
    byPath.putIfAbsent(song.path, () => []).add(song);
    byFolderAndName
        .putIfAbsent(_folderAndName(song.relativePath, song.fileName), () => [])
        .add(song);
    byTitleArtist.putIfAbsent(_titleArtist(song.title, song.artist), () => []).add(song);
  }
  final toleranceMs = (durationToleranceSeconds * Duration.millisecondsPerSecond).round();
  final songIds = <int?>[];
  final kinds = <SongMatchKind?>[];
  for (final key in keys) {
    final title = key.title.trim();
    bool hasSameLength(MatchableSong song) =>
        (song.durationMs - key.durationMs).abs() <= toleranceMs;
    Iterable<MatchableSong> checked(List<MatchableSong>? songs) =>
        isLengthAlwaysChecked ? (songs ?? const []).where(hasSameLength) : songs ?? const [];
    final candidatesByKind = <SongMatchKind, Iterable<MatchableSong>>{
      SongMatchKind.path: checked(byPath[key.path]),
      SongMatchKind.folderAndFileName: checked(
        byFolderAndName[_folderAndName(key.relativePath, key.fileName)],
      ),
      // An empty title says nothing about which song it is.
      SongMatchKind.titleArtistLength: title.isEmpty
          ? const []
          : (byTitleArtist[_titleArtist(key.title, key.artist)] ?? const []).where(hasSameLength),
    };
    final found =
        (isPresentFirst ? _firstSingle(candidatesByKind, _onlyPresent) : null) ??
        _firstSingle(candidatesByKind, _single);
    songIds.add(found?.song.id);
    kinds.add(found?.kind);
  }
  return BackupSongMatch(songIds: songIds, kinds: kinds);
}

/// The first step in which [pick] finds one song.
({MatchableSong song, SongMatchKind kind})? _firstSingle(
  Map<SongMatchKind, Iterable<MatchableSong>> candidatesByKind,
  MatchableSong? Function(List<MatchableSong> candidates) pick,
) {
  for (final MapEntry(key: kind, value: candidates) in candidatesByKind.entries) {
    final song = pick(candidates.toList());
    if (song != null) return (song: song, kind: kind);
  }
  return null;
}

MatchableSong? _single(List<MatchableSong> candidates) =>
    candidates.length == 1 ? candidates.single : _onlyPresent(candidates);

MatchableSong? _onlyPresent(List<MatchableSong> candidates) {
  final present = candidates.where((song) => !song.isMissing).toList();
  return present.length == 1 ? present.single : null;
}

String _folderAndName(String relativePath, String fileName) {
  final folder = relativePath.replaceAll('\\', '/');
  final withSlash = folder.endsWith('/') || folder.isEmpty ? folder : '$folder/';
  return fileMatchKey('$withSlash$fileName');
}

String _titleArtist(String title, String artist) =>
    '${fileMatchKey(title.trim())}\u0000${fileMatchKey(artist.trim())}';
