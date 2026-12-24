import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/backup/backup_providers.dart';
import '../../../data/backup/backup_service.dart';
import '../../../data/providers.dart';
import '../../../data/settings/settings_providers.dart';
import '../../../platform/providers.dart';
import '../settings_ports.dart';
import 'per_phone_settings.dart';

/// Makes and restores backups with this app's database, settings file and folder.
final backupServiceProvider = Provider<BackupService>(
  (ref) => BackupService(
    db: ref.watch(databaseProvider),
    settings: ref.watch(keyValueSettingsProvider),
    store: ref.watch(backupSettingsStoreProvider),
    folder: ref.watch(backupFolderProvider),
    clock: ref.watch(clockProvider),
    tuning: ref.watch(tuningProvider).backup,
    isPerPhoneSetting: isPerPhoneSetting,
    sound: ref.watch(soundServiceProvider),
    temporaryFolder: ref.watch(backupTemporaryFolderProvider),
    appVersion: ref.watch(appVersionProvider),
    runInBackground: ref.watch(backupBackgroundRunnerProvider),
  ),
);
