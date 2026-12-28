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

/// Opens a backup with [open] and walks the user through the sheets: "Restore this backup?",
/// the wrong file sheet (with "Choose another"), and "Backup restored" with Undo. Nothing
/// changes until the user taps Restore. A file with only results from the computer has its own
/// question, and a message in place of "Backup restored".
Future<void> runRestoreFlow(
  BuildContext context,
  WidgetRef ref,
  Future<RestoreOpening?> Function() open,
) async {
  final actions = ref.read(restoreActionsProvider);
  final clock = ref.read(clockProvider);
  final l10n = AppLocalizations.of(context);
  var opener = open;
  while (true) {
    final opening = await opener();
    if (opening == null || !context.mounted) return;
    switch (opening) {
      case RestoreUnreadable(:final fileName):
        showAppSnackBar(
          context,
          message: fileName == null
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
            onRestore: () => adding = _orNull(() => actions.addResults(document)),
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
            onRestore: () => restoring = _orNull(() => actions.restore(document)),
          ),
        );
        if (restoring == null) return; // Cancelled.
        final outcome = await restoring;
        if (!navigator.mounted) return;
        if (outcome == null) {
          showAppSnackBar(navigator.context, message: l10n.backupRestoreFailedSnack);
          return;
        }
        final done = await showAppBottomSheet<RestoreDoneAction>(
          context: navigator.context,
          builder: (_) =>
              RestoreDoneSheet(outcome: outcome, fileName: fileName, madeAt: madeAt, clock: clock),
        );
        if (done == RestoreDoneAction.undo) {
          final isUndone = await _tryUndo(actions, outcome);
          if (navigator.mounted) {
            showAppSnackBar(
              navigator.context,
              message: switch ((
                outcome.addedAnalysisMediaStoreIds.isNotEmpty,
                outcome.addedChordSongs > 0,
              )) {
                _ when !isUndone => l10n.backupUndoFailedSnack,
                (true, true) => l10n.backupUndoneAnalysisAndChordsStaySnack,
                (true, false) => l10n.backupUndoneAnalysisStaysSnack,
                (false, true) => l10n.backupUndoneChordsStaySnack,
                (false, false) => l10n.backupUndoneSnack,
              },
            );
          }
        }
        return;
    }
  }
}

/// Null when [write] failed: everything is as before then (`BackupService.restore`, `addResults`).
Future<T?> _orNull<T extends Object>(Future<T> Function() write) async {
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
