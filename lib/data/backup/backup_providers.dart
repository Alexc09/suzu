import 'dart:io';
import 'dart:isolate';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../platform/providers.dart';
import '../playlist_import/playlist_importer.dart' show BackgroundRunner;
import '../settings/settings_providers.dart';
import 'backup_folder.dart';

/// The backup folder, for any feature that keeps a file there.
final backupFolderProvider = Provider<BackupFolder>(
  (ref) => BackupFolder(
    ref.watch(backupFolderServiceProvider),
    ref.watch(backupSettingsStoreProvider),
  ),
);

/// Where a backup file is put together (Android's cache folder of the app).
final backupTemporaryFolderProvider = Provider<Future<Directory> Function()>(
  (ref) => getTemporaryDirectory,
);

/// Where backup zipping, unzipping and song matching run. Widget tests run them in place,
/// because a real isolate does not finish inside a widget test's fake time.
final backupBackgroundRunnerProvider = Provider<BackgroundRunner>((ref) => Isolate.run);
