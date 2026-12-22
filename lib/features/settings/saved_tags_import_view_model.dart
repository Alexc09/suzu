import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/data/analysis/analysis_running.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/saved_tags/saved_tags_format.dart';
import 'package:music_player/data/saved_tags/saved_tags_importer.dart';

import 'saved_tags_file_picker.dart';

/// Settings › AI features › Import saved tags.
@immutable
sealed class SavedTagsImportState {
  const SavedTagsImportState();
}

class SavedTagsImportIdle extends SavedTagsImportState {
  const SavedTagsImportIdle();
}

class SavedTagsImportRunning extends SavedTagsImportState {
  const SavedTagsImportRunning();
}

class SavedTagsImportDone extends SavedTagsImportState {
  const SavedTagsImportDone(this.report);

  final SavedTagsImportReport report;
}

enum SavedTagsImportProblem { notATagsFile, unreadable }

class SavedTagsImportFailed extends SavedTagsImportState {
  const SavedTagsImportFailed(this.problem);

  final SavedTagsImportProblem problem;
}

final savedTagsImportProvider =
    NotifierProvider.autoDispose<SavedTagsImportViewModel, SavedTagsImportState>(
      SavedTagsImportViewModel.new,
    );

class SavedTagsImportViewModel extends Notifier<SavedTagsImportState> {
  @override
  SavedTagsImportState build() => const SavedTagsImportIdle();

  /// Lets the user pick a file and imports it. Backing out of the picker changes nothing.
  Future<void> pickAndImport() async {
    if (state is SavedTagsImportRunning) return;
    final PickedTagsFile? file;
    try {
      file = await ref.read(savedTagsFilePickerProvider).pick();
    } on Exception catch (error) {
      debugPrint("Android's file picker failed: $error");
      return _fail(SavedTagsImportProblem.unreadable);
    }
    if (file == null || !ref.mounted) return;
    state = const SavedTagsImportRunning();
    // Read before the await so that both stay valid if the page closes meanwhile.
    final importer = ref.read(savedTagsImporterProvider);
    final analysis = ref.read(analysisControlsProvider);
    final SavedTagsImportReport report;
    try {
      report = await importer.importBytes(await file.readBytes());
    } on SavedTagsFormatException {
      return _fail(SavedTagsImportProblem.notATagsFile);
    } on FormatException {
      // Not UTF-8 text at all.
      return _fail(SavedTagsImportProblem.notATagsFile);
    } on Object catch (error) {
      // The file could not be read, or the database failed: the rows are saved all or none.
      debugPrint('Saved tags not imported: $error');
      return _fail(SavedTagsImportProblem.unreadable);
    }
    if (ref.mounted) state = SavedTagsImportDone(report);
    if (report.matchedSongCount == 0) return;
    try {
      // The screens load the new tags, and the job no longer analyses these songs.
      await analysis.resultsRestored(report.matchedMediaStoreIds);
    } on Exception catch (error) {
      // The import itself is done. At worst the job analyses songs that were waiting already.
      debugPrint('The analysis job did not take the imported tags: $error');
    }
  }

  void _fail(SavedTagsImportProblem problem) {
    if (ref.mounted) state = SavedTagsImportFailed(problem);
  }

  /// The result was shown; back to idle.
  void dismissResult() => state = const SavedTagsImportIdle();
}
