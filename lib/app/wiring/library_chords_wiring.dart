import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../data/library_chords/library_chords_controller.dart';
import '../../features/settings/analysis_settings_view_model.dart';
import '../../features/settings/app_settings.dart';
import '../../features/settings/app_settings_view_model.dart';
import '../analysis/analysis_wiring.dart';
import 'app_navigation.dart';
import 'start_up_scan.dart';

/// Keeps the run over all songs in step with Settings › AI features. Read by the main shell.
final libraryChordsRunnerProvider = Provider<void>((ref) {
  final run = ref.watch(libraryChordsProvider.notifier);
  ref.listen(
    appSettingsProvider.select((settings) => settings.isAiEnabled),
    (_, isOn) => unawaited(run.setAllowed(isOn)),
    fireImmediately: true,
  );
  // "Analyse only while charging". With "Not now" the switch only says what the next start does, and
  // it forgets that when the app closes: only the user's own change counts then.
  ref.listen(appSettingsProvider.select((settings) => settings.analysisStart), (_, start) {
    if (start != AnalysisStart.notNow) {
      unawaited(run.setOnlyWhileCharging(start == AnalysisStart.onlyWhileCharging));
    }
  });
  ref.listen(analysisSettingsProvider, (_, isChargingOnly) {
    if (ref.read(appSettingsProvider).analysisStart == AnalysisStart.notNow) {
      unawaited(run.setOnlyWhileCharging(isChargingOnly));
    }
  });
  ref.listen(libraryChordsProvider, (before, now) {
    if (before == null || !before.hasSongsLeft || !now.isFinished || now.analysedCount == 0) return;
    final context = ref.read(rootNavigatorKeyProvider).currentContext;
    if (context == null || !context.mounted) return;
    showAppSnackBar(
      context,
      message: AppLocalizations.of(context).allChordsReady(now.analysedCount),
    );
  });
});

List<Override> libraryChordsOverrides() => [
  libraryChordsStartProvider.overrideWith(
    (ref) => LibraryChordsStart(
      scanEnded: () => ref.read(startUpScanProvider).ended,
      cutOffSongIds: () => cutOffSongIds(ref),
    ),
  ),
];
