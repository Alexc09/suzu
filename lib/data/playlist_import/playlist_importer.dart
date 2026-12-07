import 'dart:async';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart';
import '../providers.dart';
import '../queries/playlist_import_queries.dart';
import '../repositories/playlist_repository.dart';
import 'playlist_check.dart';
import 'playlist_file_parser.dart';
import 'playlist_import_result.dart';
import 'playlist_song_matcher.dart';
import 'playlist_text_decoder.dart';

/// Runs [work] away from the UI thread ([Isolate.run]); tests may run it in place.
typedef BackgroundRunner = Future<R> Function<R>(FutureOr<R> Function() work);

/// Picks the new playlist's name: [baseName], or a numbered form of it when [takenNames] already
/// holds it. Comes from the screen, because the numbered form is on-screen wording.
typedef UniquePlaylistName = String Function(String baseName, List<String> takenNames);

/// Playlists › Import playlist: reads an M3U or M3U8 file, finds its songs on this phone and
/// makes a playlist of the ones found.
class PlaylistImporter {
  PlaylistImporter(
    this._db,
    this._playlists, {
    required this.durationToleranceSeconds,
    this.runInBackground = Isolate.run,
  });

  final AppDatabase _db;
  final PlaylistRepository _playlists;

  /// tuning.json `playlistImport.durationToleranceSeconds`.
  final double durationToleranceSeconds;
  final BackgroundRunner runInBackground;

  /// Imports the file called [fileName]. A file that can't be read, has no song lines or
  /// is no playlist ([isPlaylist]) gives [PlaylistImportUnreadable]. [fallbackName] names the playlist when the file name is
  /// only an extension.
  Future<PlaylistImportResult> importFile({
    required String fileName,
    required Future<List<int>> Function() readBytes,
    required UniquePlaylistName uniqueName,
    required String fallbackName,
  }) async {
    final List<int> bytes;
    try {
      bytes = await readBytes();
    } on Exception catch (error) {
      // Android couldn't hand over the file (moved, no access): the sheet says it couldn't be
      // read, which is all the user can act on.
      debugPrint('Import playlist: reading $fileName failed: $error');
      return PlaylistImportUnreadable(fileName: fileName);
    }
    final songs = await _db.importableSongs();
    final tolerance = durationToleranceSeconds;
    final fileBytes = Uint8List.fromList(bytes);
    final (entryCount: lineCount, :isReadable, :match) = await runInBackground(
      () => _readAndMatch(fileBytes, songs, tolerance),
    );
    if (!isReadable) return PlaylistImportUnreadable(fileName: fileName);

    final baseName = playlistBaseName(fileName, fallbackName: fallbackName);
    if (match.songIds.isEmpty) {
      return PlaylistImportNothingFound(
        baseName: baseName,
        lineCount: lineCount,
        missing: match.missing,
      );
    }
    final name = uniqueName(baseName, await _playlists.allNames());
    final playlistId = await _playlists.createWithSongs(name, match.songIds);
    return PlaylistImportDone(
      playlistId: playlistId,
      playlistName: name,
      songCount: match.songIds.length,
      baseName: baseName,
      lineCount: lineCount,
      missing: match.missing,
    );
  }
}

/// Decoding, parsing and matching: the part that grows with the file and the library.
({int entryCount, bool isReadable, PlaylistMatch match}) _readAndMatch(
  Uint8List bytes,
  List<ImportableSong> songs,
  double durationToleranceSeconds,
) {
  final entries = parsePlaylistText(decodePlaylistBytes(bytes));
  final match = matchPlaylistEntries(
    entries,
    songs,
    durationToleranceSeconds: durationToleranceSeconds,
  );
  return (
    entryCount: entries.length,
    isReadable: match.songIds.isNotEmpty || isPlaylist(entries),
    match: match,
  );
}

/// "Night drive.m3u8" → "Night drive". [fallbackName] when nothing is left.
String playlistBaseName(String fileName, {required String fallbackName}) {
  final base = fileName.replaceFirst(_playlistExtension, '').trim();
  return base.isEmpty ? fallbackName : base;
}

final RegExp _playlistExtension = RegExp(r'\.m3u8?$', caseSensitive: false);

final playlistImporterProvider = Provider<PlaylistImporter>(
  (ref) => PlaylistImporter(
    ref.watch(databaseProvider),
    ref.watch(playlistRepositoryProvider),
    durationToleranceSeconds: ref.watch(tuningProvider).playlistImport.durationToleranceSeconds,
  ),
);
