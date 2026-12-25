import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n/app_localizations.dart';
import '../core/widgets/undo_snackbar.dart';
import '../data/analysis/analysis_running.dart';
import '../platform/providers.dart';

/// "Start now" on a page that has nothing to show before songs are analysed. It does what "Start"
/// and, after a pause, "Resume" in Settings › AI features do.
Future<void> startAnalysisNow(BuildContext context, WidgetRef ref, {required bool isPaused}) async {
  final controls = ref.read(analysisControlsProvider);
  final library = ref.read(libraryServiceProvider);
  if (isPaused) return controls.resume();
  showAppSnackBar(context, message: AppLocalizations.of(context).settingsAnalysisStarted);
  await controls.startWithoutCharging();
  await library.requestNotificationPermission();
}
