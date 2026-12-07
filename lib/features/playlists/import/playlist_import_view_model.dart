import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/playlist_import/playlist_import_result.dart';
import '../../../data/playlist_import/playlist_importer.dart';
import '../playlist_editor.dart';
import '../playlist_names.dart';
import 'playlist_file_picker.dart';

/// The on-screen words the import needs to name a playlist (the view model has no context).
typedef PlaylistImportWording = ({
  String Function(String name, int number) numberedName,
  String fallbackName,

  /// The built-in Favourites list's name: an imported "Favourites.m3u" becomes "Favourites 2".
  String favouritesName,
});

/// What Import playlist ended with: a result to show, nothing (the picker was closed), or a
/// failure of the picker or of saving the playlist.
@immutable
class PlaylistImportOutcome {
  const PlaylistImportOutcome._({this.result, this.hasFailed = false, this.failedFile});

  static const cancelled = PlaylistImportOutcome._();

  final PlaylistImportResult? result;

  final bool hasFailed;

  /// The file of a playlist that could not be saved, for "Try again"; null when Android's picker
  /// itself failed.
  final PickedPlaylistFile? failedFile;
}

/// Playlists ⋮ › Import playlist: Android's file picker, then [PlaylistImporter]. The state is
/// true while an import runs, so a second tap does nothing.
class PlaylistImportViewModel extends Notifier<bool> {
  @override
  bool build() => false;

  bool get isWorking => state;

  /// [again] is the file of a failed import; without it the picker opens.
  Future<PlaylistImportOutcome> pickAndImport(
    PlaylistImportWording wording, {
    PickedPlaylistFile? again,
  }) async {
    if (state) return PlaylistImportOutcome.cancelled;
    state = true;
    var file = again;
    try {
      file ??= await ref.read(playlistFilePickerProvider).pick();
      if (file == null) return PlaylistImportOutcome.cancelled;
      final result = await ref
          .read(playlistImporterProvider)
          .importFile(
            fileName: file.name,
            readBytes: file.readBytes,
            uniqueName: (baseName, takenNames) => _uniqueName(baseName, takenNames, wording),
            fallbackName: wording.fallbackName,
          );
      return PlaylistImportOutcome._(result: result);
    } catch (error, stack) {
      // The picker or saving the playlist failed (an unreadable file is a result).
      // The user sees "Couldn't import the playlist"; the details go to the debug log only.
      debugPrint('Import playlist failed: $error\n$stack');
      return PlaylistImportOutcome._(hasFailed: true, failedFile: file);
    } finally {
      if (ref.mounted) state = false;
    }
  }

  /// "Rename" on the result sheet.
  Future<void> rename(int playlistId, String name) =>
      ref.read(playlistEditorProvider).rename(playlistId, name);
}

/// The file's name, or "Name 2", "Name 3" … when taken (names compare without case; the
/// built-in Favourites counts as taken).
String _uniqueName(String baseName, List<String> takenNames, PlaylistImportWording wording) =>
    suggestPlaylistName(baseName, (number) => wording.numberedName(baseName, number), [
      wording.favouritesName,
      ...takenNames,
    ]);

final playlistImportViewModelProvider = NotifierProvider.autoDispose<PlaylistImportViewModel, bool>(
  PlaylistImportViewModel.new,
);
