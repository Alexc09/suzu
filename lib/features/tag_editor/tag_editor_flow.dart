import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/own_route.dart';
import '../../core/widgets/undo_snackbar.dart';
import 'tag_editor_providers.dart';
import 'tag_editor_sheets.dart';
import 'tag_editor_view_model.dart';
import 'tag_save_service.dart';

/// Save on the editor page: the confirm sheet with progress, then the backup folder sheet, or
/// the page closes and the "Saved" snackbar (or the partial result sheet) shows. With no backup
/// folder chosen yet, the folder sheet comes first, so the confirm sheet always names a real
/// folder.
Future<void> confirmAndSaveTags(BuildContext context, TagEditorRequest request) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final viewModel = container.read(tagEditorViewModelProvider(request).notifier);
  if (container.read(tagEditorViewModelProvider(request)).backupFolderLabel == null) {
    await _chooseFolderThenSave(context, request, viewModel, isFolderUnavailable: false);
    return;
  }
  Future<TagSaveOutcome>? saving;
  await showAppBottomSheet<void>(
    context: context,
    builder: (_) => TagConfirmSheet(request: request, onSave: () => saving = viewModel.save()),
  );
  final outcome = await saving;
  if (outcome == null || !context.mounted) return;
  switch (outcome) {
    case TagSaveNeedsBackupFolder(:final isFolderUnavailable):
      await _chooseFolderThenSave(
        context,
        request,
        viewModel,
        isFolderUnavailable: isFolderUnavailable,
      );
    case TagSaveDone():
      final folderLabel = container.read(tagEditorViewModelProvider(request)).backupFolderLabel;
      // The page closes; the snackbar or result sheet shows on the list below it.
      final navigator = Navigator.of(context);
      takeOutOwnRoute<void>(context);
      if (!navigator.mounted) return;
      await _showSaveResult(navigator.context, container, outcome, folderLabel);
  }
}

/// "Choose a backup folder first"; after a folder is picked, back to the confirm sheet.
Future<void> _chooseFolderThenSave(
  BuildContext context,
  TagEditorRequest request,
  TagEditorViewModel viewModel, {
  required bool isFolderUnavailable,
}) async {
  final isChoosing = await showAppBottomSheet<bool>(
    context: context,
    builder: (_) => TagBackupFolderSheet(isFolderUnavailable: isFolderUnavailable),
  );
  if (isChoosing != true) return;
  final isPicked = await viewModel.chooseBackupFolder();
  if (isPicked && context.mounted) await confirmAndSaveTags(context, request);
}

Future<void> _showSaveResult(
  BuildContext context,
  ProviderContainer container,
  TagSaveDone outcome,
  String? folderLabel,
) async {
  if (outcome.failed.isEmpty) {
    _showSavedSnack(context, container, outcome.saved.length);
    return;
  }
  final isUndo = await showAppBottomSheet<bool>(
    context: context,
    builder: (_) => TagResultSheet(outcome: outcome, backupFolderLabel: folderLabel),
  );
  if (!context.mounted) return;
  if (isUndo ?? false) {
    await _undo(context, container);
  } else if (outcome.saved.isNotEmpty) {
    _showSavedSnack(context, container, outcome.saved.length);
  }
}

void _showSavedSnack(BuildContext context, ProviderContainer container, int savedCount) {
  final l10n = AppLocalizations.of(context);
  showAppSnackBar(
    context,
    message: savedCount == 1 ? l10n.tagEditorSavedOne : l10n.tagEditorSavedMany(savedCount),
    onUndo: () => _undo(context, container),
  );
}

/// Puts the old tags back. The message about songs that keep their new tags has an Undo of its own.
Future<void> _undo(BuildContext context, ProviderContainer container) async {
  final triedCount = container.read(tagUndoProvider).length;
  final outcome = await container.read(tagUndoProvider.notifier).undo();
  if (outcome == null || !context.mounted) return;
  final l10n = AppLocalizations.of(context);
  final message = switch (outcome) {
    TagSaveDone(:final saved, :final failed) when saved.isNotEmpty && failed.isEmpty =>
      saved.length == 1 ? l10n.tagEditorUndoneOne : l10n.tagEditorUndoneMany(saved.length),
    TagSaveDone(:final saved, :final total) when saved.isNotEmpty => l10n.tagEditorUndonePartly(
      total - saved.length,
      saved.length,
      total,
    ),
    _ => l10n.tagEditorUndoFailed(triedCount),
  };
  final isSomeLeft = container.read(tagUndoProvider).isNotEmpty;
  showAppSnackBar(
    context,
    message: message,
    onUndo: isSomeLeft ? () => _undo(context, container) : null,
  );
}
