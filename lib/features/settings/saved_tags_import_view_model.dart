import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
    NotifierProvider.autoDispose<
      SavedTagsImportViewModel,
      SavedTagsImportState
    >(SavedTagsImportViewModel.new);

class SavedTagsImportViewModel extends Notifier<SavedTagsImportState> {
  @override
  SavedTagsImportState build() => const SavedTagsImportIdle();

  /// Lets the user pick a file and imports it. Backing out of the picker changes nothing.
  Future<void> pickAndImport() async {
    if (state is SavedTagsImportRunning) return;
    final file = await ref.read(savedTagsFilePickerProvider).pick();
    if (file == null || !ref.mounted) return;
    state = const SavedTagsImportRunning();
    // Read before the await so the importer stays valid if the page closes meanwhile.
    final importer = ref.read(savedTagsImporterProvider);
    final sound = ref.read(soundRepositoryProvider);
    try {
      final path = file.path;
      final report = path != null
          ? await importer.importFile(path)
          : await importer.importJsonText(utf8.decode(await file.readBytes()));
      if (report.matchedSongCount > 0) sound.invalidate();
      if (ref.mounted) state = SavedTagsImportDone(report);
    } on SavedTagsFormatException {
      if (ref.mounted) {
        state = const SavedTagsImportFailed(
          SavedTagsImportProblem.notATagsFile,
        );
      }
    } on FormatException {
      // Not UTF-8 text at all.
      if (ref.mounted) {
        state = const SavedTagsImportFailed(
          SavedTagsImportProblem.notATagsFile,
        );
      }
    } on FileSystemException {
      if (ref.mounted) {
        state = const SavedTagsImportFailed(SavedTagsImportProblem.unreadable);
      }
    }
  }

  /// The result was shown; back to idle.
  void dismissResult() => state = const SavedTagsImportIdle();
}
