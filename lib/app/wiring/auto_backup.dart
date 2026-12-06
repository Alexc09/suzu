import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/settings/backup/backup_view_model.dart';

/// Automatic backup: when the app starts and each time it comes to the front, a backup is made
/// if one is due (Settings › Backup). A background job while the app is closed is not built yet,
/// so the wording says "when you open the app". Read once by the main shell.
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
    }),
  );
  backUpIfDue();
  final lifecycle = AppLifecycleListener(onResume: backUpIfDue);
  ref.onDispose(lifecycle.dispose);
});
