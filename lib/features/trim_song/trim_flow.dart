import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/duration_format.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../platform/trim_service.dart';
import 'trim_view_model.dart';

/// Save on the trim page: "Cut “Title” to 3:21?" (no copy is kept, so it always asks), then the
/// cut. Saved: the page closes and "Trimmed “Title” · 3:45 → 3:21" shows on the page below. The
/// user saying no to Android's prompt: nothing changes, no message. Any other problem: the page
/// stays and a snackbar says the file was not changed.
Future<void> confirmAndTrim(BuildContext context, int songId) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final state = container.read(trimSongViewModelProvider(songId));
  final song = state.song;
  final selection = state.selection;
  if (song == null || selection == null) return;
  final isConfirmed = await showAppBottomSheet<bool>(
    context: context,
    builder: (_) => TrimConfirmSheet(
      title: song.title,
      length: formatSongDuration(Duration(milliseconds: selection.keptMs)),
    ),
  );
  if (isConfirmed != true || !context.mounted) return;
  final result = await container.read(trimSongViewModelProvider(songId).notifier).save();
  if (result == null || !context.mounted) return;
  final l10n = AppLocalizations.of(context);
  final outcome = result.outcome;
  final message = switch (outcome.problem) {
    null => l10n.trimSongDone(
      result.title,
      formatSongDuration(Duration(milliseconds: result.oldDurationMs)),
      formatSongDuration(Duration(milliseconds: outcome.durationMs)),
    ),
    TrimProblem.accessDenied => null,
    TrimProblem.androidTooOld => l10n.trimSongAndroidTooOld,
    TrimProblem.notEnoughSpace => l10n.trimSongNoSpace,
    TrimProblem.restoreFailed => l10n.trimSongRestoreFailed,
    _ => l10n.trimSongFailed(result.title),
  };
  if (message == null) return;
  if (outcome.isSaved) {
    // The page closes; the snackbar shows on the list below it.
    final navigator = Navigator.of(context)..pop();
    if (navigator.mounted) showAppSnackBar(navigator.context, message: message);
  } else {
    showAppSnackBar(context, message: message);
  }
}

/// "Cut “Title” to 3:21?" / "The cut parts are removed from the file for good." with Cancel and
/// Cut and save (user's wording, 2026-12-06). Closes with true on Cut and save.
class TrimConfirmSheet extends StatelessWidget {
  const TrimConfirmSheet({super.key, required this.title, required this.length});

  final String title;
  final String length;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BottomSheetFrame(
      title: l10n.trimSongConfirmTitle(title, length),
      subtitle: l10n.trimSongConfirmBody,
      footer: SheetActions(
        gap: AppSpacing.md,
        children: [
          PillButton(
            label: l10n.trimSongCancel,
            style: PillButtonStyle.tonal,
            onPressed: () => Navigator.of(context).pop(false),
          ),
          PillButton(
            label: l10n.trimSongConfirmCut,
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
      child: const SizedBox.shrink(),
    );
  }
}
