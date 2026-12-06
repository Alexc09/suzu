import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/widgets/bottom_sheet_frame.dart';
import '../../../core/widgets/undo_snackbar.dart';
import '../../../data/backup/backup_service.dart';
import 'restore_actions.dart';
import 'restore_sheets.dart';

/// Opens a backup with [open] and walks the user through the sheets: "Restore this backup?",
/// the wrong file sheet (with "Choose another"), and "Backup restored" with Undo. Nothing
/// changes until the user taps Restore.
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
        showAppSnackBar(context, message: l10n.backupOpenFailedSnack(fileName));
        return;
      case RestoreWrongFile(:final fileName, :final problem):
        final action = await showAppBottomSheet<WrongFileAction>(
          context: context,
          builder: (_) => RestoreWrongFileSheet(problem: problem, fileName: fileName),
        );
        if (action != WrongFileAction.chooseAnother || !context.mounted) return;
        opener = actions.pickFile;
      case RestoreReady(:final fileName, :final document, :final madeAt):
        var hasFailed = false;
        final outcome = await showAppBottomSheet<RestoreOutcome>(
          context: context,
          builder: (_) => RestoreConfirmSheet(
            document: document,
            fileName: fileName,
            madeAt: madeAt,
            clock: clock,
            onRestore: () async {
              try {
                return await actions.restore(document);
              } on Exception {
                // The database work is one transaction, so a failure changed nothing there.
                hasFailed = true;
                return null;
              }
            },
          ),
        );
        if (!context.mounted) return;
        if (hasFailed) {
          showAppSnackBar(context, message: l10n.backupRestoreFailedSnack);
          return;
        }
        if (outcome == null) return;
        final done = await showAppBottomSheet<RestoreDoneAction>(
          context: context,
          builder: (_) =>
              RestoreDoneSheet(outcome: outcome, fileName: fileName, madeAt: madeAt, clock: clock),
        );
        if (done == RestoreDoneAction.undo) {
          await actions.undo(outcome);
          if (context.mounted) showAppSnackBar(context, message: l10n.backupUndoneSnack);
        }
        return;
    }
  }
}
