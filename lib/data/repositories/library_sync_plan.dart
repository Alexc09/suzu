import '../database/app_database.dart';
import 'scanned_song.dart';

/// What a scan changes in the songs table. Pure data, built off the UI
/// thread.
class LibrarySyncPlan {
  const LibrarySyncPlan({
    required this.newSongs,
    required this.changedSongs,
    required this.missingSongIds,
    required this.unchangedCount,
  });

  final List<ScannedSong> newSongs;

  /// Existing song id → its new scan data (also songs that came back).
  final Map<int, ScannedSong> changedSongs;

  /// Present songs the scan did not find.
  final List<int> missingSongIds;
  final int unchangedCount;
}

/// Compares a scan with the songs table.
///
/// Ids stay stable: a scanned song takes the row with the same MediaStore
/// id, else the row with the same relative path and file name (MediaStore
/// ids change when Android rebuilds its index). Every row not taken is
/// marked missing; rows are never deleted, so plays, playlists and fixes
/// survive a file that is away for a while.
LibrarySyncPlan planLibrarySync(List<Song> existing, List<ScannedSong> scan) {
  final byMediaStoreId = <int, Song>{};
  final byPathKey = <String, Song>{};
  for (final song in existing) {
    byMediaStoreId[song.mediaStoreId] = song;
    byPathKey[_pathKey(song.relativePath, song.fileName)] = song;
  }

  final takenIds = <int>{};
  final newSongs = <ScannedSong>[];
  final changed = <int, ScannedSong>{};
  var unchanged = 0;
  for (final scanned in scan) {
    var match = byMediaStoreId[scanned.mediaStoreId];
    if (match != null && takenIds.contains(match.id)) match = null;
    match ??= byPathKey[_pathKey(scanned.relativePath, scanned.fileName)];
    if (match == null || takenIds.contains(match.id)) {
      newSongs.add(scanned);
      continue;
    }
    takenIds.add(match.id);
    if (_isSame(match, scanned)) {
      unchanged++;
    } else {
      changed[match.id] = scanned;
    }
  }

  return LibrarySyncPlan(
    newSongs: newSongs,
    changedSongs: changed,
    missingSongIds: [
      for (final song in existing)
        if (!takenIds.contains(song.id) && !song.isMissing) song.id,
    ],
    unchangedCount: unchanged,
  );
}

String _pathKey(String relativePath, String fileName) =>
    '$relativePath\u0000$fileName';

bool _isSame(Song song, ScannedSong scanned) =>
    !song.isMissing &&
    song.mediaStoreId == scanned.mediaStoreId &&
    song.path == scanned.path &&
    song.relativePath == scanned.relativePath &&
    song.fileName == scanned.fileName &&
    song.title == scanned.title &&
    song.artist == scanned.artist &&
    song.album == scanned.album &&
    song.albumArtist == scanned.albumArtist &&
    song.albumId == scanned.albumId &&
    song.genre == scanned.genre &&
    song.trackNumber == scanned.trackNumber &&
    song.year == scanned.year &&
    song.durationMs == scanned.durationMs &&
    song.sizeBytes == scanned.sizeBytes &&
    song.mimeType == scanned.mimeType &&
    song.dateAddedSec == scanned.dateAddedSec &&
    song.dateModifiedSec == scanned.dateModifiedSec;
