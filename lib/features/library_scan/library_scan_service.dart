import 'package:flutter/foundation.dart' show debugPrint;
import 'package:music_player/data/database/app_database.dart' show Song;
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/data/settings/unfinished_trims_store.dart';
import 'package:music_player/platform/library_service.dart';
import 'package:music_player/platform/music_folder_rules.dart';
import 'package:music_player/platform/song_rescue_service.dart';

import 'music_folder_choices.dart';
import 'music_places.dart';
import 'song_record_mapping.dart';

/// The two steps a scan goes through, for the progress line. The bridge returns every song at
/// once, so there is no per-file count to show.
enum LibraryScanPhase { findingSongs, savingChanges }

/// What one finished scan did.
class LibraryScanOutcome {
  const LibraryScanOutcome({required this.report, required this.songCount});

  final LibrarySyncReport report;

  /// Songs in the library after the scan (missing files not counted).
  final int songCount;

  bool get hasChanges => report.addedCount + report.updatedCount + report.missingCount > 0;
}

/// Scans the ticked folders (every folder in a place to look for music, except those the user
/// unticked) and applies the result
/// to the songs table.
///
/// Throws [AudioPermissionDeniedException] (from the platform) when music access is off.
class LibraryScanService {
  LibraryScanService(
    this._library,
    this._repository,
    this._choices,
    this._places,
    this._findBrokenSongs,
    this._unfinishedTrims,
    this._startWasCut,
  );

  final LibraryService _library;
  final LibraryRepository _repository;
  final MusicFolderChoices _choices;
  final MusicPlaces _places;
  final Future<List<BrokenSong>> Function() _findBrokenSongs;
  final UnfinishedTrimsStore _unfinishedTrims;

  /// Moves the song's lyrics (`LyricShifts.startWasCut`).
  final Future<void> Function(Song song, int cutMs) _startWasCut;

  Future<LibraryScanOutcome> scanPickedFolders({
    void Function(LibraryScanPhase phase)? onPhase,
  }) async {
    onPhase?.call(LibraryScanPhase.findingSongs);
    // From listing to saving in one go, so a Delete from phone or its Undo waits for the scan
    // instead of being undone by a file list taken before it.
    final report = await _repository.oneAtATime(() async {
      // A folder the user never saw (new in Music) counts as ticked. Nothing is ticked until
      // the user chose once (first start).
      final listed = await _places.filter(await _library.listMusicFolders());
      final picked = await _choices.tickedPaths(listed) ?? const <String>{};
      final records = await _library.scanSongs(picked.toList()..sort());
      onPhase?.call(LibraryScanPhase.savingChanges);
      // The bridge includes subfolders, but the picker lists every folder that directly holds
      // songs and the user may untick a subfolder of a ticked one. Keep only the ticked folders'
      // own songs.
      final songs = [
        for (final record in records)
          if (picked.contains(parentFolder(record.path))) scannedSongFromRecord(record),
      ];
      // Trims run in this line too, so a note found here is of one that the app's end cut short.
      final report = await _repository.applyScan(
        songs,
        cutOffPaths: await _cutOffPaths(),
        unfinishedTrims: await _unfinishedTrims.read(),
      );
      final cutStartMsById = report.cutStartMsById;
      for (final song in await _repository.songsByIds(cutStartMsById.keys)) {
        await _startWasCut(song, cutStartMsById[song.id]!);
      }
      for (final path in report.settledTrimPaths) {
        await _unfinishedTrims.note(path, null);
      }
      return report;
    });
    return LibraryScanOutcome(report: report, songCount: await _repository.presentSongCount());
  }

  /// The files whose save was cut off; null when Kotlin can't say.
  Future<Set<String>?> _cutOffPaths() async {
    try {
      return {for (final song in await _findBrokenSongs()) song.path};
    } on Object catch (error) {
      debugPrint('Could not look for broken songs before a scan is saved: $error');
      return null;
    }
  }
}
