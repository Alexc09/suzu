import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/widgets/bottom_sheet_frame.dart';
import '../../../core/widgets/undo_snackbar.dart';
import '../../../data/backup/backup_service.dart';
import 'backup_wording.dart';
import 'restore_actions.dart';
import 'restore_sheets.dart';
import 'song_restore_flow.dart';
import 'song_restore_sheet.dart';
import 'song_restore_stage.dart';
import 'song_restore_view_model.dart';

/// Opens a backup with [open] and walks the user through the sheets: "Restore this backup?",
/// the wrong file sheet (with "Choose another"), and "Backup restored" with Undo. Nothing
/// changes until the user taps Restore. A file with only results from the computer has its own
/// question, and a message in place of "Backup restored". A backup with songs goes on in
/// [runSongRestoreFlow]. While one is being restored, its sheet opens in place of all this.
Future<void> runRestoreFlow(
  BuildContext context,
  WidgetRef ref,
  Future<RestoreOpening?> Function() open,
) async {
  final songRestore = ref.read(songRestoreViewModelProvider.notifier);
  if (songRestore.stage?.isBusy ?? false) return showSongRestoreSheet(context, songRestore);
  final actions = ref.read(restoreActionsProvider);
  final clock = ref.read(clockProvider);
  final l10n = AppLocalizations.of(context);
  var opener = open;
  while (true) {
    final opening = await opener();
    if (opening == null || !context.mounted) return;
    switch (opening) {
      case RestoreUnreadable(:final fileName, :final isPhoneFull):
        showAppSnackBar(
          context,
          message: isPhoneFull
              ? l10n.songRestoreFilledUpBody
              : fileName == null
              ? l10n.openedFileFailedNoName
              : l10n.backupOpenFailedSnack(fileName),
        );
        return;
      case RestoreWrongFile(:final fileName, :final problem):
        final action = await showAppBottomSheet<WrongFileAction>(
          context: context,
          builder: (_) => RestoreWrongFileSheet(problem: problem, fileName: fileName),
        );
        if (action != WrongFileAction.chooseAnother || !context.mounted) return;
        opener = actions.pickFile;
      case RestoreNeedsMusicAccess(:final openAgain):
        if (!await askForMusicAccess(context, songRestore) || !context.mounted) return;
        opener = openAgain;
      case RestoreSaveToPhoneFirst():
        await showAppBottomSheet<void>(
          context: context,
          builder: (_) => const RestoreFromCloudSheet(),
        );
        return;
      case RestoreWithSongs():
        final navigator = Navigator.of(context, rootNavigator: true);
        final restoring = await runSongRestoreFlow(context, ref, opening);
        if (restoring == null) return;
        await _tellOutcome(
          navigator,
          actions,
          clock,
          restoring.outcome,
          opening.fileName,
          opening.madeAt,
        );
        return;
      case RestoreReady(:final fileName, :final document, :final madeAt)
          when document.holdsOnlyResults:
        final navigator = Navigator.of(context, rootNavigator: true);
        Future<AddedResults?>? adding;
        await showAppBottomSheet<void>(
          context: context,
          builder: (_) => RestoreConfirmSheet(
            document: document,
            fileName: fileName,
            madeAt: madeAt,
            clock: clock,
            onRestore: () => adding = restoreOrNull(() => actions.addResults(document)),
          ),
        );
        if (adding == null) return; // Cancelled.
        final added = await adding;
        if (!navigator.mounted) return;
        showAppSnackBar(
          navigator.context,
          message: added == null ? l10n.backupRestoreFailedSnack : addedResultsMessage(l10n, added),
        );
        return;
      case RestoreReady(:final fileName, :final document, :final madeAt):
        // Over the whole app: the result is told even if this page is gone by then.
        final navigator = Navigator.of(context, rootNavigator: true);
        Future<RestoreOutcome?>? restoring;
        await showAppBottomSheet<void>(
          context: context,
          builder: (_) => RestoreConfirmSheet(
            document: document,
            fileName: fileName,
            madeAt: madeAt,
            clock: clock,
            onRestore: () => restoring = restoreOrNull(() => actions.restore(document)),
          ),
        );
        if (restoring == null) return; // Cancelled.
        final outcome = await restoring;
        await _tellOutcome(navigator, actions, clock, outcome, fileName, madeAt);
        return;
    }
  }
}

/// "Backup restored" with Undo, or that it failed ([outcome] is null).
Future<void> _tellOutcome(
  NavigatorState navigator,
  RestoreActions actions,
  Clock clock,
  RestoreOutcome? outcome,
  String fileName,
  DateTime madeAt,
) async {
  if (!navigator.mounted) return;
  final l10n = AppLocalizations.of(navigator.context);
  if (outcome == null) {
    showAppSnackBar(navigator.context, message: l10n.backupRestoreFailedSnack);
    return;
  }
  final done = await showAppBottomSheet<RestoreDoneAction>(
    context: navigator.context,
    builder: (_) =>
        RestoreDoneSheet(outcome: outcome, fileName: fileName, madeAt: madeAt, clock: clock),
  );
  if (done != RestoreDoneAction.undo) return;
  final isUndone = await _tryUndo(actions, outcome);
  if (!navigator.mounted) return;
  showAppSnackBar(
    navigator.context,
    message: isUndone ? restoreUndoneMessage(l10n, outcome) : l10n.backupUndoFailedSnack,
  );
}

/// Null when [write] failed: everything is as before then (`BackupService.restore`, `addResults`).
Future<T?> restoreOrNull<T extends Object>(Future<T> Function() write) async {
  try {
    return await write();
  } on Exception catch (error) {
    debugPrint('Restore failed: $error');
    return null;
  }
}

Future<bool> _tryUndo(RestoreActions actions, RestoreOutcome outcome) async {
  try {
    await actions.undo(outcome);
    return true;
  } on Exception catch (error) {
    debugPrint('Undo restore failed: $error');
    return false;
  }
}
