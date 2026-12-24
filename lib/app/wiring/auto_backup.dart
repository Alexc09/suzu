import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/settings/settings_providers.dart';
import '../../features/settings/backup/backup_view_model.dart';
import '../../features/settings/backup/backup_wiring.dart';
import '../../features/settings/settings_ports.dart';

/// Automatic backup: when the app starts and each time it comes to the front, a backup is made
/// if one is due (Settings › Backup). While the app is closed, Kotlin's daily job makes it
/// (lib/app/background_backup.dart); the job is set to match the settings at each start too, so
/// an app updated from a version without the job gets it. Read once by the main shell.
final autoBackupRunnerProvider = Provider<void>((ref) {
  void backUpIfDue() => unawaited(
    ref.read(backupViewModelProvider.notifier).backUpIfDue().catchError((
      Object error,
      StackTrace stack,
    ) {
      // A folder problem is shown on Settings › Backup already; anything else is a bug.
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'automatic backup',
          context: ErrorDescription('while making an automatic backup'),
        ),
      );
      return null;
    }),
  );
  // Also when no backup is due: a backup ended in the middle leaves up to twice its size.
  unawaited(ref.read(backupServiceProvider).deleteLeftovers());
  backUpIfDue();
  unawaited(_scheduleBackgroundBackup(ref));
  final lifecycle = AppLifecycleListener(onResume: backUpIfDue);
  ref.onDispose(lifecycle.dispose);
});

Future<void> _scheduleBackgroundBackup(Ref ref) async {
  final settings = await ref.read(backupSettingsStoreProvider).read();
  await ref.read(automaticBackupScheduleProvider)(isOn: settings.isAutomaticBackupPossible);
}
