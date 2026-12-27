import '../config/tuning.dart';
import '../database/app_database.dart';
import '../settings/unfinished_trims_store.dart' show UnfinishedTrim;
import 'scanned_song.dart';

/// What a scan changes in the songs table. Pure data, built off the UI
/// thread.
class LibrarySyncPlan {
  const LibrarySyncPlan({
    required this.newSongs,
    required this.changedSongs,
    required this.missingSongIds,
    required this.unchangedCount,
    this.otherSongIds = const {},
    this.otherSongIdsWithNewTitle = const {},
    this.haveMediaStoreIdsMoved = false,
    this.changedCoverMediaStoreIds = const {},
    this.otherSoundMediaStoreIds = const [],
    this.changedFileMediaStoreIds = const [],
    this.trimmedSongIds = const {},
    this.cutStartMsById = const {},
    this.settledTrimPaths = const [],
    this.songIdsWithoutLength = const {},
    this.songIdsWithNewFacts = const {},
  });

  final List<ScannedSong> newSongs;

  /// Existing song id → its new scan data (also songs that came back).
  final Map<int, ScannedSong> changedSongs;

  /// Present songs the scan did not find.
  final List<int> missingSongIds;
  final int unchangedCount;

  /// Rows whose file is another song now, under the same name: what was worked out from the old
  /// file no longer fits.
  final Set<int> otherSongIds;

  /// Those of [otherSongIds] whose title changed too: the user's tag corrections were surely
  /// about the old song.
  final Set<int> otherSongIdsWithNewTitle;

  /// A known song has another MediaStore id than before.
  final bool haveMediaStoreIdsMoved;

  /// Songs that may show another cover than before: those whose file changed, and the songs of the
  /// same albums, as a song without a picture of its own shows one from its album.
  final Set<int> changedCoverMediaStoreIds;

  /// Files that hold another song now than the last scan found under their MediaStore id: an
  /// analysis of the old one does not fit.
  final List<int> otherSoundMediaStoreIds;

  /// The other files with another size or length than before.
  final List<int> changedFileMediaStoreIds;

  /// Songs that were trimmed right before the app was closed.
  final Set<int> trimmedSongIds;

  /// Those of [trimmedSongIds] that lost sound at their start, and how much: their lyrics are not
  /// moved yet.
  final Map<int, int> cutStartMsById;

  /// The noted trims whose file has changed, cut or not: their notes can go. While a file looks as
  /// before its note stays, as Android may not have read the cut file yet.
  final List<String> settledTrimPaths;

  /// Rows whose length may be the old file's, while Android finds none in the new one: it goes, and
  /// the song is analysed again, which measures it.
  final Set<int> songIdsWithoutLength;

  /// Known songs with another title, artist, album or length than before: what a queued song carries
  /// along. A new MediaStore id gets into the queue in another way (docs/architecture.md).
  final Set<int> songIdsWithNewFacts;
}

/// Compares a scan with the songs table.
///
/// The user's favourites, ratings, playlists and plays hang on a row, so a scanned song must find
/// its own row again. A MediaStore id alone says little: Android numbers the songs again when it
/// rebuilds its index. The rules are in [_matchRows]; in doubt a song gets a new row. Every row not
/// taken is marked missing; rows are never deleted, so everything survives a file that is away for
/// a while.
///
/// A file that can't be judged now leaves its row's tags, size and length as they are
/// ([_canBeJudged]), so that a later scan still compares with the whole old file.
///
/// A length that Suzu measured stays while the file sounds the same ([_lengthOf]). Trim song measures
/// it, and Android only guesses it for an MP3 without a length header. The guess is kept beside it
/// ([Song.guessedDurationMs]), and Android's next length is compared with both ([_areLengthsApart]).
///
/// A file that a trim cut right before the app was closed ([unfinishedTrims]: the notes by path) is
/// the song of its row, when its title and length say so ([_isTrimmed]).
LibrarySyncPlan planLibrarySync(
  List<Song> existing,
  List<ScannedSong> scan, {
  LibraryTuning tuning = const LibraryTuning(),
  Set<String>? cutOffPaths = const {},
  Map<String, UnfinishedTrim> unfinishedTrims = const {},
}) {
  final toleranceMs = (tuning.sameSongToleranceSeconds * Duration.millisecondsPerSecond).round();
  final rowByScanned = _matchRows(existing, scan, toleranceMs, cutOffPaths ?? const {});

  final newSongs = <ScannedSong>[];
  final changed = <int, ScannedSong>{};
  final otherSongIds = <int>{};
  final otherSongIdsWithNewTitle = <int>{};
  final otherSoundMediaStoreIds = <int>[];
  final changedFileMediaStoreIds = <int>[];
  final trimmedSongIds = <int>{};
  final cutStartMsById = <int, int>{};
  final settledTrimPaths = <String>[];
  final songIdsWithoutLength = <int>{};
  final songIdsWithNewFacts = <int>{};
  final changedFileIds = <int>{};
  final albumIdsOfChangedFiles = <int>{};
  final knownMediaStoreIds = {for (final row in existing) row.mediaStoreId};
  var haveMediaStoreIdsMoved = false;
  var unchanged = 0;
  for (final (index, found) in scan.indexed) {
    final row = rowByScanned[index];
    if (row == null) {
      newSongs.add(found);
      if (knownMediaStoreIds.contains(found.mediaStoreId)) {
        otherSoundMediaStoreIds.add(found.mediaStoreId);
        changedFileIds.add(found.mediaStoreId);
      }
      continue;
    }
    final canBeJudged = _canBeJudged(row, found, toleranceMs, cutOffPaths);
    // While it can't be judged the row keeps the old size, which then differs in every scan.
    if (row.dateModifiedSec != found.dateModifiedSec ||
        (canBeJudged && row.sizeBytes != found.sizeBytes)) {
      changedFileIds.add(found.mediaStoreId);
      albumIdsOfChangedFiles.addAll([row.albumId, found.albumId]);
    }
    final trim = unfinishedTrims[found.path];
    final scanned = canBeJudged
        ? found.withLength(_lengthOf(row, found, trim, toleranceMs))
        : _withFactsOf(row, found);
    final isMoved = row.mediaStoreId != scanned.mediaStoreId;
    if (isMoved) haveMediaStoreIdsMoved = true;
    final isChanged = !_hasSameSize(row, scanned) || row.durationMs != scanned.durationMs;
    if (trim != null && isChanged) settledTrimPaths.add(scanned.path);
    final isTrimmed = trim != null && isChanged && _isTrimmed(row, scanned, trim, toleranceMs);
    if (isTrimmed) {
      trimmedSongIds.add(row.id);
      if (trim.cutStartMs > 0) cutStartMsById[row.id] = trim.cutStartMs;
    }
    final isOther = !isTrimmed && _isOtherSong(row, scanned, toleranceMs);
    if (isOther) {
      otherSongIds.add(row.id);
      if (!_hasSameTitle(row, scanned)) otherSongIdsWithNewTitle.add(row.id);
    }
    final hasLostLength = row.durationMs > 0 && scanned.durationMs <= 0;
    if (hasLostLength) songIdsWithoutLength.add(row.id);
    if (isOther ||
        isTrimmed ||
        hasLostLength ||
        (isMoved && knownMediaStoreIds.contains(scanned.mediaStoreId))) {
      otherSoundMediaStoreIds.add(scanned.mediaStoreId);
    } else if (row.sizeBytes != scanned.sizeBytes || row.durationMs != scanned.durationMs) {
      changedFileMediaStoreIds.add(scanned.mediaStoreId);
    }
    if (_isSame(row, scanned)) {
      unchanged++;
    } else {
      changed[row.id] = scanned;
      if (!_hasSameFacts(row, scanned)) songIdsWithNewFacts.add(row.id);
    }
  }

  final takenIds = {for (final row in rowByScanned) ?row?.id};
  return LibrarySyncPlan(
    newSongs: newSongs,
    changedSongs: changed,
    missingSongIds: [
      for (final song in existing)
        if (!takenIds.contains(song.id) && !song.isMissing) song.id,
    ],
    unchangedCount: unchanged,
    otherSongIds: otherSongIds,
    otherSongIdsWithNewTitle: otherSongIdsWithNewTitle,
    haveMediaStoreIdsMoved: haveMediaStoreIdsMoved,
    changedCoverMediaStoreIds: {
      ...changedFileIds,
      for (final song in scan)
        if (albumIdsOfChangedFiles.contains(song.albumId)) song.mediaStoreId,
    },
    otherSoundMediaStoreIds: otherSoundMediaStoreIds,
    changedFileMediaStoreIds: changedFileMediaStoreIds,
    trimmedSongIds: trimmedSongIds,
    cutStartMsById: cutStartMsById,
    settledTrimPaths: settledTrimPaths,
    songIdsWithoutLength: songIdsWithoutLength,
    songIdsWithNewFacts: songIdsWithNewFacts,
  );
}

/// Whether what the scan found says something about the song of [row]. Not when Android has not read
/// the file yet (it gives 0 where the row has a size or length, and not because the file has none),
/// and not while the save that cut the file off can be undone; [cutOffPaths] null: that may be so for
/// each file that looks like another song, or that changed and has no length to tell.
bool _canBeJudged(Song row, ScannedSong found, int toleranceMs, Set<String>? cutOffPaths) {
  final isRead =
      (found.sizeBytes > 0 || row.sizeBytes <= 0) &&
      (found.durationMs > 0 || found.hasNoLength || row.durationMs <= 0);
  final mayBeCutOff =
      cutOffPaths?.contains(found.path) ??
      (_isOtherSong(row, found, toleranceMs) || (found.hasNoLength && !_hasSameSize(row, found)));
  return isRead && !mayBeCutOff;
}

/// The length for [row] when its file is [found]. An unchanged file keeps the row's. So does a changed
/// one when only its tags or the cover changed:
/// - Android's guess is about the one it made before.
/// - Android finds no length, and the title is the same (Edit tags has put a new title in the row
///   already). With another title it may be another song: 0, not known.
/// After a trim that the app's end cut short it is the noted one, if Android has none or guesses.
int _lengthOf(Song row, ScannedSong found, UnfinishedTrim? trim, int toleranceMs) {
  final hasRowsLength =
      _isUnchangedFile(row, found) || (found.hasNoLength && _hasSameSize(row, found));
  if (hasRowsLength && row.durationMs > 0) return row.durationMs;
  if (found.hasNoLength) {
    return _hasSameTitle(row, found) ? trim?.lengthMs ?? row.durationMs : found.durationMs;
  }
  if (trim != null && _isTrimmed(row, found, trim, toleranceMs)) {
    return trim.isLengthGuessed ? trim.lengthMs : found.durationMs;
  }
  final guessedMs = row.guessedDurationMs;
  final isSameGuess = guessedMs != null && (guessedMs - found.durationMs).abs() <= toleranceMs;
  return isSameGuess ? row.durationMs : found.durationMs;
}

/// Whether the changed file of [row] is the one [trim] cut: it has the title and about the noted
/// length. A guessed length of the cut file can be anything, so there it is enough that it is not the
/// old one: then only the tags changed, and the trim never got to its cut.
bool _isTrimmed(Song row, ScannedSong scanned, UnfinishedTrim trim, int toleranceMs) =>
    _hasSameTitle(row, scanned) &&
    ((scanned.durationMs - trim.lengthMs).abs() <= toleranceMs ||
        (trim.isLengthGuessed && _isOtherSong(row, scanned, toleranceMs)));

/// Where the file of [found] is, with the tags, size and length of [row].
ScannedSong _withFactsOf(Song row, ScannedSong found) => ScannedSong(
  mediaStoreId: found.mediaStoreId,
  path: found.path,
  relativePath: found.relativePath,
  fileName: found.fileName,
  title: row.title,
  artist: row.artist,
  album: row.album,
  albumArtist: row.albumArtist,
  albumId: row.albumId,
  genre: row.genre,
  trackNumber: row.trackNumber,
  year: row.year,
  durationMs: row.durationMs,
  sizeBytes: row.sizeBytes,
  mimeType: found.mimeType,
  dateAddedSec: found.dateAddedSec,
  dateModifiedSec: found.dateModifiedSec,
  guessedDurationMs: row.guessedDurationMs,
);

/// The row of each scanned song, in scan order; null for a new song. The steps, each for the whole
/// scan before the next one, so no song takes a row that fits another song better:
/// 1. The row with its MediaStore id has exactly its size and length ([_isExactlyFile]), and the row
///    at its path is clearly another song, or at least another file while the titles say that the
///    song is the one of the id: files that swapped names, or took the name of a deleted one. Not
///    when that row's own file is still at its path: this one is a copy then.
/// 2. The row at its path.
/// 3. A row with its folder and file name on another storage volume, unless clearly another song.
/// 4. The row with its MediaStore id, when the file agrees ([_isSameFile]): renamed or moved.
/// 5. The only row left whose file is gone and had its name, size and length, when no other new file
///    has them too ([_matchMovedFiles]): copied to another folder and deleted in the old one.
/// The song of a cut-off file ([cutOffPaths]) is always the one at its path.
List<Song?> _matchRows(
  List<Song> existing,
  List<ScannedSong> scan,
  int toleranceMs,
  Set<String> cutOffPaths,
) {
  final byPath = <String, List<Song>>{};
  final byFolderAndName = <String, List<Song>>{};
  final byMediaStoreId = <int, List<Song>>{};
  for (final song in existing) {
    byPath.putIfAbsent(song.path, () => []).add(song);
    byFolderAndName
        .putIfAbsent(_folderAndName(song.relativePath, song.fileName), () => [])
        .add(song);
    byMediaStoreId.putIfAbsent(song.mediaStoreId, () => []).add(song);
  }

  // By path, so the order of the scan never decides who gets a row.
  final order = [for (var i = 0; i < scan.length; i++) i]
    ..sort((a, b) => scan[a].path.compareTo(scan[b].path));
  final rowByScanned = List<Song?>.filled(scan.length, null);
  final takenIds = <int>{};
  void match(
    List<Song>? Function(ScannedSong scanned) rowsOf,
    bool Function(Song row, ScannedSong scanned) fits,
  ) {
    for (final index in order) {
      if (rowByScanned[index] != null) continue;
      final scanned = scan[index];
      final row = _best([
        for (final row in rowsOf(scanned) ?? const <Song>[])
          if (!takenIds.contains(row.id) && fits(row, scanned)) row,
      ], (row) => _isSameFile(row, scanned, toleranceMs));
      if (row == null) continue;
      rowByScanned[index] = row;
      takenIds.add(row.id);
    }
  }

  bool isOtherSong(Song row, ScannedSong s) => _isOtherSong(row, s, toleranceMs);
  bool isSameFile(Song row, ScannedSong s) => _isSameFile(row, s, toleranceMs);
  final scannedByPath = {for (final scanned in scan) scanned.path: scanned};
  bool isStillAtItsPath(Song row) {
    final scanned = scannedByPath[row.path];
    return scanned != null && _isExactlyFile(row, scanned);
  }

  bool isFileOfRowElsewhere(Song row, ScannedSong s) {
    final rowsAtPath = byPath[s.path];
    if (rowsAtPath == null || cutOffPaths.contains(s.path)) return false;
    if (!_isExactlyFile(row, s) || isStillAtItsPath(row)) return false;
    return rowsAtPath.every(
      (atPath) =>
          isOtherSong(atPath, s) ||
          (!_isExactlyFile(atPath, s) && !_hasSameTitle(atPath, s) && _hasSameTitle(row, s)),
    );
  }

  List<Song>? sameFolderAndName(ScannedSong s) =>
      byFolderAndName[_folderAndName(s.relativePath, s.fileName)];

  match((s) => byMediaStoreId[s.mediaStoreId], isFileOfRowElsewhere);
  match((s) => byPath[s.path], (_, _) => true);
  match(sameFolderAndName, isSameFile);
  match(sameFolderAndName, (row, s) => !isOtherSong(row, s));
  match((s) => byMediaStoreId[s.mediaStoreId], isSameFile);
  _matchMovedFiles(
    [
      for (final row in existing)
        if (!takenIds.contains(row.id) && !isStillAtItsPath(row)) row,
    ],
    scan,
    rowByScanned,
    toleranceMs,
  );
  return rowByScanned;
}

/// Gives a row of [rowsLeft] (their files are gone, now or since an earlier scan) to the scanned song
/// without one in [rowByScanned] that has its file name, size and length. Only when each is the
/// other's only choice: of two copies nothing says which one is the user's song, so both are new.
///
/// A file in an unticked folder or on a card that is out counts as gone too: the copy the user can
/// play gets the favourites and plays, and the old file is a new song if it comes back.
void _matchMovedFiles(
  List<Song> rowsLeft,
  List<ScannedSong> scan,
  List<Song?> rowByScanned,
  int toleranceMs,
) {
  if (rowsLeft.isEmpty) return;
  final newByNameAndSize = <(String, int), List<int>>{};
  for (final (index, scanned) in scan.indexed) {
    if (rowByScanned[index] != null) continue;
    newByNameAndSize.putIfAbsent((scanned.fileName, scanned.sizeBytes), () => []).add(index);
  }
  if (newByNameAndSize.isEmpty) return;

  final rowsByNewSong = <int, List<Song>>{};
  final newSongsByRowId = <int, List<int>>{};
  for (final row in rowsLeft) {
    for (final index in newByNameAndSize[(row.fileName, row.sizeBytes)] ?? const <int>[]) {
      if (!_hasSameSizeAndLength(row, scan[index], toleranceMs)) continue;
      rowsByNewSong.putIfAbsent(index, () => []).add(row);
      newSongsByRowId.putIfAbsent(row.id, () => []).add(index);
    }
  }
  for (final MapEntry(key: index, value: rows) in rowsByNewSong.entries) {
    if (rows.length == 1 && newSongsByRowId[rows.single.id]!.length == 1) {
      rowByScanned[index] = rows.single;
    }
  }
}

/// Of several rows: a present one before a missing one, then one that is the same file, then the
/// newest.
Song? _best(List<Song> rows, bool Function(Song row) isSameFile) {
  if (rows.length <= 1) return rows.firstOrNull;
  int rank(Song row) => (row.isMissing ? 0 : 2) + (isSameFile(row) ? 1 : 0);
  return rows.reduce((a, b) {
    final byRank = rank(a).compareTo(rank(b));
    return (byRank != 0 ? byRank : a.id.compareTo(b.id)) >= 0 ? a : b;
  });
}

/// The file has the row's size, or its title and about its length.
bool _isSameFile(Song row, ScannedSong scanned, int toleranceMs) =>
    _hasSameSize(row, scanned) ||
    (_hasSameTitle(row, scanned) &&
        _areLengthsKnown(row, scanned) &&
        !_areLengthsApart(row, scanned, toleranceMs));

bool _hasSameSizeAndLength(Song row, ScannedSong scanned, int toleranceMs) =>
    _hasSameSize(row, scanned) &&
    _areLengthsKnown(row, scanned) &&
    !_areLengthsApart(row, scanned, toleranceMs);

/// The file has another size and clearly another length. After Trim song the row already holds the
/// new ones.
bool _isOtherSong(Song row, ScannedSong scanned, int toleranceMs) =>
    !_hasSameSize(row, scanned) &&
    _areLengthsKnown(row, scanned) &&
    _areLengthsApart(row, scanned, toleranceMs);

/// The file has the row's size and length. A length measured by Trim song is not Android's: then
/// Android's guess, or the title and the change date, say it.
bool _isExactlyFile(Song row, ScannedSong scanned) =>
    _hasSameSize(row, scanned) &&
    _areLengthsKnown(row, scanned) &&
    (row.durationMs == scanned.durationMs ||
        row.guessedDurationMs == scanned.durationMs ||
        (_isUnchangedFile(row, scanned) && _hasSameTitle(row, scanned)));

bool _isUnchangedFile(Song row, ScannedSong scanned) =>
    _hasSameSize(row, scanned) && row.dateModifiedSec == scanned.dateModifiedSec;

/// Android gives a size or length of 0 while it has not read the file yet.
bool _hasSameSize(Song row, ScannedSong scanned) =>
    row.sizeBytes > 0 && row.sizeBytes == scanned.sizeBytes;

bool _areLengthsKnown(Song row, ScannedSong scanned) =>
    row.durationMs > 0 && scanned.durationMs > 0;

/// From the row's length, and from Android's guess where there is one: a file made anew with a right
/// length header, or by Suzu, has the measured one.
bool _areLengthsApart(Song row, ScannedSong scanned, int toleranceMs) => [
  row.durationMs,
  ?row.guessedDurationMs,
].every((lengthMs) => (lengthMs - scanned.durationMs).abs() > toleranceMs);

bool _hasSameTitle(Song row, ScannedSong scanned) => row.title.trim() == scanned.title.trim();

/// See [LibrarySyncPlan.songIdsWithNewFacts].
bool _hasSameFacts(Song row, ScannedSong scanned) =>
    row.title == scanned.title &&
    row.artist == scanned.artist &&
    row.album == scanned.album &&
    row.durationMs == scanned.durationMs;

String _folderAndName(String relativePath, String fileName) => '$relativePath\u0000$fileName';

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
    song.guessedDurationMs == scanned.guessedDurationMs &&
    song.sizeBytes == scanned.sizeBytes &&
    song.mimeType == scanned.mimeType &&
    song.dateAddedSec == scanned.dateAddedSec &&
    song.dateModifiedSec == scanned.dateModifiedSec;
