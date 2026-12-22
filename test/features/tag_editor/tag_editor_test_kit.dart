import 'dart:io';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:music_player/core/clock.dart' as core;
import 'package:music_player/data/backup/backup_providers.dart';
import 'package:music_player/data/backup/tag_backup_file.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/backup_settings_store.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/tag_editor/edited_song.dart';
import 'package:music_player/features/tag_editor/tag_editor_providers.dart';
import 'package:music_player/platform/fake_backup_folder_service.dart';
import 'package:music_player/platform/fake_tag_editor_service.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/platform/tag_editor_service.dart';

import '../../data/test_kit.dart';

/// Shared made-up songs for the tag editor tests.

const TagFileProblem unsupported = TagFileProblem.unsupportedFileType;

EditedSong editedSong(
  int songId, {
  Map<String, List<String>> tags = const {},
  TagFileProblem? readProblem,
  String? fileName,
}) => EditedSong(
  songId: songId,
  mediaStoreId: 100 + songId,
  listTitle: 'Song $songId',
  path: '/storage/emulated/0/Music/Test/${fileName ?? 'song $songId.mp3'}',
  relativePath: 'Music/Test/',
  fileName: fileName ?? 'song $songId.mp3',
  fileTags: tags,
  readProblem: readProblem,
);

/// One phone for the tag editor: an in-memory database and settings file (with a backup folder
/// unless [hasBackupFolder] is false), fake files, a fake backup folder and a fixed clock
/// (6 Dec 2026, 09:30).
class TagEditorPhone {
  TagEditorPhone({bool hasBackupFolder = true})
    : store = InMemorySettingsStore(
        hasBackupFolder
            ? const {
                BackupSettingsStore.folderUriKey: backupFolderUri,
                BackupSettingsStore.folderLabelKey: 'Backups',
              }
            : const {},
      );

  static const String backupFolderUri = 'content://tree/primary%3AMusic%2FBackups';

  final AppDatabase db = inMemoryDatabase();
  final InMemorySettingsStore store;
  final FakeTagEditorService files = FakeTagEditorService();
  final FakeBackupFolderService backupFolder = FakeBackupFolderService();
  final core.FixedClock clock = core.FixedClock(DateTime(2026, 12, 6, 9, 30));

  List<Override> get overrides => [
    databaseProvider.overrideWithValue(db),
    sharedSettingsStoreProvider.overrideWithValue(store),
    backupFolderServiceProvider.overrideWithValue(backupFolder),
    tagEditorServiceProvider.overrideWithValue(files),
    core.clockProvider.overrideWithValue(clock),
    tagBackupTemporaryFolderProvider.overrideWithValue(() async => Directory.systemTemp),
    backupBackgroundRunnerProvider.overrideWithValue(<R>(work) async => await work()),
  ];

  /// Seeds made-up songs (media store ids 1…n) with these file tags; returns their song ids.
  Future<List<int>> seed(List<Map<String, List<String>>> tagsPerSong) async {
    final ids = await seedSongs(db, [
      for (final (index, tags) in tagsPerSong.indexed)
        scannedSong(index + 1, title: tags['TITLE']?.join(', ')),
    ]);
    for (final (index, tags) in tagsPerSong.indexed) {
      files.addFile(index + 1, tags);
    }
    return ids;
  }

  /// The tags.json inside a tag backup in the backup folder.
  TagBackup backupNamed(String fileName) {
    final bytes = backupFolder.filesByFolder[backupFolderUri]![fileName]!.bytes;
    return decodeTagBackupZip(bytes);
  }
}
