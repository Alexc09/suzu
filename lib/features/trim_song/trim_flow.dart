import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/duration_format.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/own_route.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../platform/trim_service.dart';
import 'trim_sheets.dart';
import 'trim_view_model.dart';

/// Save on the trim page: "Cut “Title” to 3:21?" (no copy is kept, so it always asks), then the
/// cut, with the sheet open. Saved: the page closes and "Trimmed “Title” · 3:45 → 3:21" shows on
/// the page below. The user saying no to Android's prompt: nothing changes, no message. Any other
/// problem: a sheet says what happened, and the handles stay where they were.
Future<void> confirmAndTrim(BuildContext context, int songId) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final viewModel = container.read(trimSongViewModelProvider(songId).notifier);
  await viewModel.stopPreview();
  if (!context.mounted) return;
  // Kept here, so the outcome arrives even if the sheet was dragged away meanwhile.
  Future<TrimSaveResult?>? saving;
  await showAppBottomSheet<void>(
    context: context,
    builder: (_) => TrimConfirmSheet(songId: songId, onCut: () => saving = viewModel.save()),
  );
  final result = await saving;
  if (result == null || !context.mounted) return;
  final problem = result.outcome.problem;
  if (problem == TrimProblem.accessDenied) return;
  if (problem != null) {
    await showAppBottomSheet<void>(
      context: context,
      builder: (_) => TrimFailedSheet(
        title: result.title,
        problem: problem,
        rescuedPath: result.outcome.rescuedPath,
      ),
    );
    return;
  }
  final message = AppLocalizations.of(context).trimSongDone(
    result.title,
    formatSongDuration(Duration(milliseconds: result.oldDurationMs)),
    formatSongDuration(Duration(milliseconds: result.outcome.durationMs)),
  );
  // The page closes; the message shows on the list below it.
  final navigator = Navigator.of(context);
  takeOutOwnRoute<void>(context);
  if (navigator.mounted) showAppSnackBar(navigator.context, message: message);
}
