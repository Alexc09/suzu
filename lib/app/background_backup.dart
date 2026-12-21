import 'dart:async';
import 'dart:ui' show DartPluginRegistrant;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/config/tuning_loader.dart';
import '../data/providers.dart' as data;
import '../data/settings/settings_providers.dart';
import '../data/settings/settings_store.dart';
import '../features/settings/backup/backup_view_model.dart';
import '../features/settings/settings_ports.dart';
import '../platform/automatic_backup_service.dart';
import '../platform/bridge/bridge.g.dart' show BackgroundBackupJobHostApi, BackgroundBackupOutcome;
import 'app_version.dart';

/// The background backup (Kotlin's daily job while the app is closed): Settings › Backup's own
/// automatic backup, with the same providers, so the file and the recorded times are the same
/// as when the app makes it. [container] holds the real services; tests pass fakes.
Future<BackgroundBackupOutcome> runBackgroundBackup(ProviderContainer container) async {
  final result = await container.read(backupViewModelProvider.notifier).backUpIfDue();
  return switch (result) {
    BackupSaved() => BackgroundBackupOutcome.saved,
    BackupNotSaved() => BackgroundBackupOutcome.failed,
    // No file needed (nothing of the user's yet, or nothing changed): done, like a backup not due.
    null ||
    BackupNothingToSave() ||
    BackupUnchanged() ||
    BackupFolderNotPicked() ||
    BackupAlreadyRunning() => BackgroundBackupOutcome.notDue,
  };
}

/// What `backgroundBackupMain` runs in the job's engine (no screen): loads what `main` loads
/// for a backup (the settings file, tuning.json, the app version), makes the backup if one is
/// due, and always tells Kotlin it finished, so the engine is shut down.
Future<void> runBackgroundBackupEngine() async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  var outcome = BackgroundBackupOutcome.failed;
  ProviderContainer? container;
  try {
    container = ProviderContainer(
      overrides: [
        sharedSettingsStoreProvider.overrideWithValue(JsonFileSettingsStore()),
        data.tuningProvider.overrideWithValue(await loadTuning(rootBundle)),
        appVersionProvider.overrideWithValue(await loadAppVersion()),
      ],
    );
    outcome = await runBackgroundBackup(container);
  } catch (error, stack) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'automatic backup',
        context: ErrorDescription('while making a background backup'),
      ),
    );
  } finally {
    container?.dispose();
    await BackgroundBackupJobHostApi().reportFinished(outcome);
  }
}

/// How long the app's start waits for a background backup still running. A backup takes a few
/// seconds; past this the app starts anyway rather than hang on its splash screen.
const Duration backgroundBackupWaitLimit = Duration(seconds: 20);

/// Called by `main` before it reads the settings file: a background backup still running writes
/// its time into that file, and the screen keeps a copy in memory once read.
Future<void> waitForBackgroundBackup(AutomaticBackupService service) async {
  try {
    await service.waitForBackgroundBackup().timeout(backgroundBackupWaitLimit);
  } on TimeoutException {
    debugPrint('A background backup is still running; starting anyway');
  } on PlatformException catch (error) {
    debugPrint('Could not ask about a background backup: $error');
  }
}
