import '../../platform/models.dart' show OpenedFile, isOpenedFile;
import 'dart:isolate';

import 'package:drift/drift.dart';

import '../clock.dart';
import '../config/tuning.dart';
import '../database/app_database.dart';
import '../queries/analysis_queries.dart' show trimmedSongAnalysis;
import '../queries/library_song.dart';
import '../settings/unfinished_trims_store.dart' show UnfinishedTrim;
import 'library_sync_plan.dart';
import 'scanned_song.dart';

export 'scanned_song.dart';

class LibrarySyncReport {
  const LibrarySyncReport({
    required this.addedCount,
    required this.updatedCount,
    required this.unchangedCount,
    required this.missingCount,
    this.haveMediaStoreIdsMoved = false,
    this.changedCoverMediaStoreIds = const {},
    this.settledTrimPaths = const [],
    this.cutStartMsById = const {},
    this.songIdsWithNewFacts = const {},
  });

  final int addedCount;

  /// Songs whose details changed, or that came back after being missing.
  final int updatedCount;
  final int unchangedCount;

  /// Songs newly marked missing by this scan.
  final int missingCount;

  /// Android gave a known song another id, so what is kept in memory by id may be another song's.
  final bool haveMediaStoreIdsMoved;

  /// See [LibrarySyncPlan.changedCoverMediaStoreIds].
  final Set<int> changedCoverMediaStoreIds;

  /// See [LibrarySyncPlan.settledTrimPaths].
  final List<String> settledTrimPaths;

  /// See [LibrarySyncPlan.cutStartMsById].
  final Map<int, int> cutStartMsById;

  /// See [LibrarySyncPlan.songIdsWithNewFacts].
  final Set<int> songIdsWithNewFacts;

  @override
  String toString() =>
      'LibrarySyncReport(added $addedCount, updated '
      '$updatedCount, unchanged $unchangedCount, missing $missingCount)';
}

/// A folder the user picked.
class PickedFolder {
  const PickedFolder({required this.path, required this.relativePath});
  final String path;
  final String relativePath;
}

/// Told that the files of the songs with these MediaStore ids changed (see
/// `AnalysisControls.songFilesChanged`).
typedef SongFilesChanged =
    Future<void> Function(List<int> mediaStoreIds, {required bool isSoundSame});

/// For tests without song analysis.
Future<void> ignoreSongFilesChanged(List<int> mediaStoreIds, {required bool isSoundSame}) async {}

/// The songs table and the picked folders.
class LibraryRepository {
  LibraryRepository(
    this._db,
    this._clock, {
    this._openedFileSong = _noOpenedFile,
    this._tuning = const LibraryTuning(),
    this._songFilesChanged = ignoreSongFilesChanged,
  });

  static Future<Song?> _noOpenedFile(int songId) async => null;

  final AppDatabase _db;
  final Clock _clock;
  final LibraryTuning _tuning;
  final SongFilesChanged _songFilesChanged;
  final Future<Song?> Function(int songId) _openedFileSong;

  /// The end of the last job started with [oneAtATime].
  Future<void> _lastJob = Future.value();

  /// Runs [job] after every job started here before it has finished, so a scan (from listing
  /// the files to [applyScan]) and Delete from phone or its Undo ([setSongsMissing]) never
  /// overlap: a scan that listed a file before it went to the trash would show the song again,
  /// and one that listed before an Undo would hide it again. Trim song, Edit tags and
  /// "Put the song back" run here too: a scan next to them could take the cut file for another song,
  /// or write back the length or tags it listed before. Never call it from inside [job], nor from a
  /// queue edit: a job here may wait for the queue, never the other way round.
  Future<T> oneAtATime<T>(Future<T> Function() job) {
    final result = _lastJob.then((_) => job());
    _lastJob = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  /// Applies a full scan: new songs are added, changed ones updated, and
  /// songs not in the scan marked missing (never deleted). A file that is another song now loses
  /// what was worked out from the old one, so it is analysed again; favourites, ratings, playlists
  /// and plays stay with its place in the library.
  ///
  /// [cutOffPaths]: the files whose save was cut off and that the user can still put back. Their
  /// songs stay as they are, whatever the file looks like now. Null when that is not known: then a
  /// song whose file looks like another one stays as it is until a later scan.
  ///
  /// [unfinishedTrims]: the notes by path of files that a trim may have cut just before the app
  /// was closed. Such a file is the same song, and gets what [trimmedSongAnalysis] says.
  Future<LibrarySyncReport> applyScan(
    List<ScannedSong> scan, {
    Set<String>? cutOffPaths = const {},
    Map<String, UnfinishedTrim> unfinishedTrims = const {},
  }) async {
    final existing = await _db.songQueries.allSongs();
    final plan = await _planInBackground(existing, scan, _tuning, cutOffPaths, unfinishedTrims);
    // Before the rows change: no result of an old file may be saved after that.
    if (plan.otherSoundMediaStoreIds case final ids when ids.isNotEmpty) {
      await _songFilesChanged(ids, isSoundSame: false);
    }
    if (plan.changedFileMediaStoreIds case final ids when ids.isNotEmpty) {
      await _songFilesChanged(ids, isSoundSame: true);
    }
    await _db.songQueries.applySync(
      inserts: [for (final song in plan.newSongs) _insertRow(song)],
      updatesById: {
        for (final MapEntry(key: id, value: song) in plan.changedSongs.entries)
          id: _updateRow(song, hasLostLength: plan.songIdsWithoutLength.contains(id)),
      },
      missingIds: plan.missingSongIds,
      staleResultIds: plan.otherSongIds,
      staleFixIds: plan.otherSongIdsWithNewTitle,
      trimmedIds: plan.trimmedSongIds,
    );
    return LibrarySyncReport(
      addedCount: plan.newSongs.length,
      updatedCount: plan.changedSongs.length,
      unchangedCount: plan.unchangedCount,
      missingCount: plan.missingSongIds.length,
      haveMediaStoreIdsMoved: plan.haveMediaStoreIdsMoved,
      changedCoverMediaStoreIds: plan.changedCoverMediaStoreIds,
      settledTrimPaths: plan.settledTrimPaths,
      cutStartMsById: plan.cutStartMsById,
      songIdsWithNewFacts: plan.songIdsWithNewFacts,
    );
  }

  Stream<List<Song>> watchPresentSongs() => _db.songQueries.watchPresentSongs();

  /// Present songs with only the list-row columns, live, by id.
  Stream<List<LibrarySong>> watchLibrarySongs() => _db.songQueries.watchLibrarySongs();

  /// Present songs of [songIds] with the list-row columns, in that order.
  Future<List<LibrarySong>> librarySongsByIds(List<int> songIds) =>
      _db.songQueries.librarySongsByIds(songIds);

  /// The rows of [songIds]. A file opened from another app ([isOpenedFile]) has one too, made from
  /// the file itself, so the player and its screens show it like any song.
  Future<List<Song>> songsByIds(Iterable<int> songIds) async => [
    ...await _db.songQueries.songsByIds(songIds),
    for (final id in songIds.toSet())
      if (isOpenedFile(id)) ?await _openedFileSong(id),
  ];

  /// The MediaStore ids of the present songs on the albums of the songs with [mediaStoreIds],
  /// themselves included. A song without a cover of its own shows one of its album.
  Future<Set<int>> mediaStoreIdsOnAlbumsOf(Iterable<int> mediaStoreIds) =>
      _db.songQueries.mediaStoreIdsOnAlbumsOf(mediaStoreIds);

  /// The library song that [file] is: the same MediaStore id, else the same name and size (most
  /// file managers and chat apps give an address of their own). Null when it is not in the library.
  Future<Song?> presentSongOfFile(OpenedFile file) => _db.songQueries.presentSongOfFile(
    mediaStoreId: file.mediaStoreId,
    fileName: file.fileName,
    sizeBytes: file.sizeBytes,
  );

  /// The rows of [songIds] that lists may show (missing and deleted songs left out).
  Future<List<Song>> presentSongsByIds(Iterable<int> songIds) =>
      _db.songQueries.presentSongsByIds(songIds);

  /// Ids of the songs lists leave out (files gone or deleted from the phone).
  Future<Set<int>> missingSongIds() => _db.songQueries.missingSongIds();

  /// Ticks after every change to the songs table (a scan, a tag edit, Delete from phone and its
  /// Undo), so lists built from song ids can load again.
  Stream<void> watchSongsChanged() =>
      _db.tableUpdates(TableUpdateQuery.onTable(_db.songs)).map((_) {});

  /// Hides (Delete from phone) or shows again (Undo) these songs in every list, after any scan
  /// that is running ([oneAtATime]). See `SongQueries.setSongsMissing`.
  Future<void> setSongsMissing(Iterable<int> songIds, {required bool isMissing}) =>
      oneAtATime(() => _db.songQueries.setSongsMissing(songIds, isMissing: isMissing));

  Future<int> presentSongCount() => _db.songQueries.presentSongCount();

  Future<List<String>> presentRelativePaths() => _db.songQueries.presentRelativePaths();

  /// Writes the tag editor's new title, artist, album, album artist, genre, year and track
  /// number into the songs' rows.
  Future<void> updateSongRows(Map<int, SongsCompanion> rowsBySongId) =>
      _db.songQueries.updateSongRows(rowsBySongId);

  Future<List<MusicFolder>> pickedFolders() => _db.songQueries.pickedMusicFolders();

  Future<void> setPickedFolders(List<PickedFolder> folders) {
    final now = _clock();
    return _db.songQueries.replaceMusicFolders([
      for (final folder in folders)
        MusicFoldersCompanion.insert(
          path: folder.path,
          relativePath: folder.relativePath,
          addedAt: now,
        ),
    ]);
  }
}

/// Top-level so the isolate closure captures only its arguments, never the
/// repository (which holds the database and cannot be sent).
Future<LibrarySyncPlan> _planInBackground(
  List<Song> existing,
  List<ScannedSong> scan,
  LibraryTuning tuning,
  Set<String>? cutOffPaths,
  Map<String, UnfinishedTrim> unfinishedTrims,
) => Isolate.run(
  () => planLibrarySync(
    existing,
    scan,
    tuning: tuning,
    cutOffPaths: cutOffPaths,
    unfinishedTrims: unfinishedTrims,
  ),
);

SongsCompanion _insertRow(ScannedSong s) => SongsCompanion.insert(
  mediaStoreId: s.mediaStoreId,
  path: s.path,
  relativePath: s.relativePath,
  fileName: s.fileName,
  title: s.title,
  artist: s.artist,
  album: s.album,
  albumArtist: s.albumArtist,
  albumId: s.albumId,
  genre: Value(s.genre),
  trackNumber: Value(s.trackNumber),
  year: Value(s.year),
  durationMs: s.durationMs,
  sizeBytes: s.sizeBytes,
  mimeType: s.mimeType,
  dateAddedSec: s.dateAddedSec,
  dateModifiedSec: s.dateModifiedSec,
  guessedDurationMs: Value(s.guessedDurationMs),
);

/// A length of 0 is one Android does not know: it never replaces the one that the analysis may have
/// saved since the scan read the rows, unless that one is an old file's ([hasLostLength]).
SongsCompanion _updateRow(ScannedSong s, {required bool hasLostLength}) => _insertRow(s).copyWith(
  isMissing: const Value(false),
  durationMs: s.durationMs > 0 || hasLostLength ? Value(s.durationMs) : const Value.absent(),
);
