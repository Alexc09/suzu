import '../../platform/song_restore_service.dart';
import '../logic/file_match_key.dart';
import '../logic/smart_rules.dart';
import 'backup_analysis.dart';
import 'backup_chords.dart';
import 'backup_document.dart';

/// Where a file is, as the library keeps it.
typedef SongPlaceOnPhone = ({String relativePath, String fileName});

/// `/storage/emulated/0/` (the phone's own storage) or `/storage/1A2B-3C4D/` (a card).
final RegExp _storageRoot = RegExp(r'^/storage/(?:emulated/\d+|(?!emulated/)[^/]+)/');

/// The folder of [path] from its storage's root, with a trailing slash (empty for a file directly
/// there), and its name. Null for a path outside the phone's storage and cards.
SongPlaceOnPhone? songPlaceOf(String path) {
  final root = _storageRoot.firstMatch(path);
  if (root == null) return null;
  final nameStart = path.lastIndexOf('/') + 1;
  return (relativePath: path.substring(root.end, nameStart), fileName: path.substring(nameStart));
}

/// [backup] with the places its songs have on this phone now, as [songs] say, so that a restore finds
/// each song by its path, for certain. That is its song list, the songs of its AI results and chords,
/// and the folders in the rules of smart playlists.
///
/// A song that was left out keeps its old path: the file that is there now, or another copy of it, can
/// still be found the usual way. Only when that place belongs to another song of the backup now, it is
/// found by title, artist and length alone; else its playlist entries would become the other song. Pure.
BackupDocument withPlacedSongs(BackupDocument backup, List<RestoredSong> songs) {
  final places = _Places(songs, backup.songs);
  return BackupDocument(
    createdAt: backup.createdAt,
    appVersion: backup.appVersion,
    songs: [for (final song in backup.songs) places.keyOf(song)],
    playlists: backup.playlists,
    favourites: backup.favourites,
    ratings: backup.ratings,
    notes: backup.notes,
    playEvents: backup.playEvents,
    labelFixes: backup.labelFixes,
    tagFamilyFixes: backup.tagFamilyFixes,
    pinnedLabels: backup.pinnedLabels,
    settings: backup.settings,
    soundSettings: backup.soundSettings,
    smartPlaylists: switch (backup.smartPlaylists) {
      final playlists? => [
        for (final playlist in playlists)
          BackupSmartPlaylist(
            name: playlist.name,
            createdAt: playlist.createdAt,
            updatedAt: playlist.updatedAt,
            rules: [for (final rule in playlist.rules) places.ruleOf(rule)],
            sort: playlist.sort,
          ),
      ],
      null => null,
    },
    ownProgressions: backup.ownProgressions,
    analysis: switch (backup.analysis) {
      final analysis? => BackupAnalysis([
        for (final song in analysis.songs)
          BackupSongAnalysis(song: places.keyOf(song.song), result: song.result),
      ]),
      null => null,
    },
    chordPicks: backup.chordPicks,
    lyricShifts: backup.lyricShifts,
    chords: switch (backup.chords) {
      final chords? => BackupChords([
        for (final song in chords.songs)
          BackupSongChords(song: places.keyOf(song.song), results: song.results),
      ]),
      null => null,
    },
  );
}

class _Places {
  _Places(List<RestoredSong> songs, List<BackupSongKey> inBackup) {
    final foldersInRules = {for (final song in inBackup) song.path: song.relativePath};
    for (final song in songs) {
      final before = songPlaceOf(song.path);
      switch (song) {
        case PlacedSong(:final path, :final pathHere):
          _pathHere[path] = pathHere;
          _pathsHere.add(fileMatchKey(pathHere));
          final here = songPlaceOf(pathHere);
          if (here == null) continue;
          _oldPlacesByPlaceHere
              .putIfAbsent(_placeKey(here), () => {})
              .add(before == null ? null : _placeKey(before));
          // Android 7 to 9 keep the whole path as the folder of a song on a card.
          for (final folder in {?before?.relativePath, ?foldersInRules[path]}) {
            if (folder != here.relativePath) {
              _foldersHere.putIfAbsent(folder, () => {}).add(here.relativePath);
            }
          }
        case LeftOutSong(:final path, :final fileInTheWay):
          _leftOut.add(path);
          if (fileInTheWay != null && fileMatchKey(fileInTheWay) == fileMatchKey(path)) {
            _oldPathsWithFile.add(path);
          }
      }
    }
  }

  final Map<String, String> _pathHere = {};
  final Set<String> _pathsHere = {};
  final Set<String> _leftOut = {};

  /// The left-out songs whose old path has a file on this phone, such as the song after an edit.
  final Set<String> _oldPathsWithFile = {};

  /// The places of the songs that are here, each with the places those songs had before.
  final Map<String, Set<String?>> _oldPlacesByPlaceHere = {};

  /// The new folders of the songs of a folder; only of those that are in another one now.
  final Map<String, Set<String>> _foldersHere = {};

  /// Compares as `matchBackupSongs` does.
  static String _placeKey(SongPlaceOnPhone place) =>
      fileMatchKey('${place.relativePath}${place.fileName}');

  BackupSongKey keyOf(BackupSongKey song) {
    if (_pathHere[song.path] case final pathHere?) {
      final here = songPlaceOf(pathHere);
      return _keyAt(
        song,
        path: pathHere,
        relativePath: here?.relativePath ?? song.relativePath,
        fileName: here?.fileName ?? song.fileName,
      );
    }
    return _isPlaceOfAnother(song) ? _keyAt(song, path: '', relativePath: '', fileName: '') : song;
  }

  bool _isPlaceOfAnother(BackupSongKey song) {
    // That file, and not one with the same folder and name on another storage.
    if (_oldPathsWithFile.contains(song.path) && !_pathsHere.contains(fileMatchKey(song.path))) {
      return false;
    }
    final place =
        songPlaceOf(song.path) ?? (relativePath: song.relativePath, fileName: song.fileName);
    final key = _placeKey(place);
    final oldPlaces = _oldPlacesByPlaceHere[key];
    if (oldPlaces == null) return false;
    // Not in the backup's own list: its file was gone already when the backup was made. The song that
    // had the same folder and name then, on another storage, stands for it as always.
    return _leftOut.contains(song.path) || !oldPlaces.contains(key);
  }

  static BackupSongKey _keyAt(
    BackupSongKey song, {
    required String path,
    required String relativePath,
    required String fileName,
  }) => BackupSongKey(
    path: path,
    relativePath: relativePath,
    fileName: fileName,
    title: song.title,
    artist: song.artist,
    album: song.album,
    durationMs: song.durationMs,
  );

  /// The folder stays in the rule: songs can still be in it, or come there later.
  SmartRule ruleOf(SmartRule rule) {
    if (rule.field != SmartField.folder || _foldersHere.isEmpty) return rule;
    final values = {...rule.values, for (final value in rule.values) ..._newFoldersOf(value)};
    return values.length == rule.values.length ? rule : rule.copyWith(values: values.toList());
  }

  /// Where the songs in [folder] and its subfolders are now. For `Songs/` whose `Songs/Pop/` is at
  /// `Music/Songs/Pop/` now, that is `Music/Songs/`.
  Iterable<String> _newFoldersOf(String folder) sync* {
    final start = folder.endsWith('/') ? folder : '$folder/';
    for (final MapEntry(key: before, value: foldersHere) in _foldersHere.entries) {
      if (!before.startsWith(start)) continue;
      final below = before.substring(start.length);
      for (final here in foldersHere) {
        final top = here.endsWith(below) ? here.substring(0, here.length - below.length) : '';
        // Never a whole top folder such as Music for songs that are deeper in it.
        yield top.endsWith('/') && top.indexOf('/') < top.length - 1 ? top : here;
      }
    }
  }
}
