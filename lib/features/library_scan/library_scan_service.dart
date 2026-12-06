import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/platform/library_service.dart';
import 'package:music_player/platform/music_folder_rules.dart';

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

/// Scans the picked folders and applies the result to the songs table.
///
/// Throws [AudioPermissionDeniedException] (from the platform) when music access is off.
class LibraryScanService {
  LibraryScanService(this._library, this._repository);

  final LibraryService _library;
  final LibraryRepository _repository;

  Future<LibraryScanOutcome> scanPickedFolders({
    void Function(LibraryScanPhase phase)? onPhase,
  }) async {
    onPhase?.call(LibraryScanPhase.findingSongs);
    // From listing to saving in one go, so a Delete from phone or its Undo waits for the scan
    // instead of being undone by a file list taken before it.
    final report = await _repository.oneAtATime(() async {
      final pickedPaths = [for (final folder in await _repository.pickedFolders()) folder.path];
      final records = await _library.scanSongs(pickedPaths);
      onPhase?.call(LibraryScanPhase.savingChanges);
      // The bridge includes subfolders, but the picker lists every folder that directly holds
      // songs and the user may untick a subfolder of a ticked one. Keep only the ticked folders'
      // own songs.
      final picked = pickedPaths.toSet();
      final songs = [
        for (final record in records)
          if (picked.contains(parentFolder(record.path))) scannedSongFromRecord(record),
      ];
      return _repository.applyScan(songs);
    });
    return LibraryScanOutcome(report: report, songCount: await _repository.presentSongCount());
  }
}
