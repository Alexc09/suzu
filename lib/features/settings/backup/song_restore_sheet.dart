import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show SemanticsService;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/bottom_sheet_frame.dart';
import '../../../core/widgets/own_route.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/save_or_tell.dart';
import '../../../core/widgets/undo_snackbar.dart';
import '../../../data/backup/song_restore_result.dart';
import '../../../platform/song_restore_service.dart';
import 'backup_widgets.dart';
import 'backup_wording.dart';
import 'restore_sheets.dart';
import 'song_restore_stage.dart';
import 'song_restore_view_model.dart';
import 'song_restore_widgets.dart';

/// The title of the sheet, and the message on other pages. Null while the restore runs.
String? songRestoreMessage(AppLocalizations l10n, SongRestoreStage stage) => switch (stage) {
  BringingSongsBack() || RestoringPlaylists() => null,
  SongsNotAllBack(:final end) => switch (end) {
    SongRestoreStopped(:final addedSongs) =>
      addedSongs == 0 ? l10n.songRestoreStoppedNothingSnack : l10n.songRestoreStoppedSnack,
    SongRestoreNoRoom() => l10n.songRestoreNoRoomTitle,
    SongRestoreFileGone() => l10n.songRestoreFileGoneTitle,
    SongRestoreCutOff() => l10n.songRestoreCutOffTitle,
    SongRestoreFailed() || SongRestoreSongsBack() => l10n.songRestoreFailedTitle,
  },
  PlaylistsWait() => l10n.songRestoreWaitTitle,
  RestoredSongsNotFound(:final missing) => l10n.songRestoreMissingTitle(missing.songs.length),
  PlaylistsNotRestored() => l10n.songRestoreNotFinishedTitle,
  AllRestored() || AllRestoredEarlier() => l10n.backupDoneTitle,
};

/// Shows the restore that runs, or its end or question.
Future<void> showSongRestoreSheet(BuildContext context, SongRestoreViewModel viewModel) async {
  final stage = viewModel.stage;
  if (stage == null || stage.isOnlyMessage) return;
  await whileSongRestoreSheetIsOpen(
    context,
    viewModel,
    () => showAppBottomSheet<RestoreDoneAction>(
      context: context,
      builder: (_) => const SongRestoreSheet(),
    ),
  );
}

/// Around every sheet with a [SongRestoreSheet] in it. What it showed when it closed counts as seen;
/// "Undo restore" is done here.
Future<void> whileSongRestoreSheetIsOpen(
  BuildContext context,
  SongRestoreViewModel viewModel,
  Future<RestoreDoneAction?> Function() show,
) async {
  if (viewModel.isSheetOpen) return;
  final navigator = Navigator.of(context, rootNavigator: true);
  viewModel.isSheetOpen = true;
  final RestoreDoneAction? action;
  try {
    action = await show();
  } finally {
    viewModel.isSheetOpen = false;
  }
  final stage = viewModel.stage;
  // Not told: it came while another part of the sheet showed.
  if (stage == null || !stage.hasSheetToShow || !viewModel.wasTold(stage)) return;
  await viewModel.seen(stage);
  if (action != RestoreDoneAction.undo || stage is! AllRestored) return;
  var isUndone = true;
  try {
    await viewModel.undo(stage.result);
  } on Exception catch (error) {
    debugPrint('Undo restore failed: $error');
    isUndone = false;
  }
  if (!navigator.mounted) return;
  final l10n = AppLocalizations.of(navigator.context);
  showAppSnackBar(
    navigator.context,
    message: !isUndone
        ? l10n.backupUndoFailedSnack
        : stage.result.added == 0
        ? restoreUndoneMessage(l10n, stage.result.userData)
        : l10n.songRestoreUndoneSnack,
  );
}

/// The restore of a backup with songs: how far it is, and then what came of it. The restore goes on
/// when the sheet is closed.
class SongRestoreSheet extends ConsumerWidget {
  const SongRestoreSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(songRestoreViewModelProvider, (before, stage) {
      // A message tells it, or nobody has to.
      if (stage == null || stage.isOnlyMessage) {
        return takeOutOwnRoute<RestoreDoneAction>(context);
      }
      if (stage.runtimeType == before.runtimeType) return;
      // The sheet stays and only its words change, which a screen reader does not notice.
      final l10n = AppLocalizations.of(context);
      SemanticsService.sendAnnouncement(
        View.of(context),
        songRestoreMessage(l10n, stage) ??
            (stage is BringingSongsBack
                ? l10n.songRestoreRunningTitle
                : l10n.songRestoreFinishingTitle),
        Directionality.of(context),
      );
    });
    final stage = ref.watch(songRestoreViewModelProvider);
    final viewModel = ref.read(songRestoreViewModelProvider.notifier);
    if (stage != null && stage.hasSheetToShow && viewModel.isSheetOpen) viewModel.claim(stage);
    final clock = ref.watch(clockProvider);
    return KeyedSubtree(
      key: ValueKey(stage?.runtimeType ?? BringingSongsBack),
      child: switch (stage) {
        // The first number comes a moment after the start.
        null || BringingSongsBack() || SongsNotAllBack(end: SongRestoreStopped()) => _BringingBack(
          stage is BringingSongsBack ? stage : null,
        ),
        RestoringPlaylists() || AllRestoredEarlier() => const _PlaylistsComing(),
        SongsNotAllBack(:final end) => _NotAllBack(end),
        PlaylistsWait() => _Question(stage, clock: clock),
        RestoredSongsNotFound(:final missing) => _NotFound(missing),
        PlaylistsNotRestored(:final reason) => _NotRestored(reason),
        AllRestored(:final result, :final fileName) => RestoreDoneSheet(
          outcome: result.userData,
          fileName: fileName,
          madeAt: result.userData.restored.createdAt,
          clock: clock,
          songs: result,
        ),
      },
    );
  }
}

class _BringingBack extends ConsumerWidget {
  const _BringingBack(this.stage);

  final BringingSongsBack? stage;

  static const int _wholePercent = 100;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final progress = stage?.progress;
    return BottomSheetFrame(
      title: l10n.songRestoreRunningTitle,
      footer: SheetActions(
        children: [
          PillButton(
            label: l10n.chordsStop,
            style: PillButtonStyle.tonal,
            onPressed: stage == null || stage!.isStopping
                ? null
                : () => unawaited(ref.read(songRestoreViewModelProvider.notifier).stop()),
          ),
        ],
      ),
      child: _ProgressPart(
        text: songRestoreProgressText(l10n, progress),
        value: (progress?.percent ?? 0) / _wholePercent,
        note: l10n.songRestoreRunningNote,
      ),
    );
  }
}

/// "212 of 610".
String songRestoreProgressText(AppLocalizations l10n, SongRestoreRunning? progress) =>
    progress == null || progress.songCount == 0
    ? l10n.songRestoreCheckingBody
    : l10n.songRestoreRunningBody(progress.songsDone, progress.songCount);

class _PlaylistsComing extends StatelessWidget {
  const _PlaylistsComing();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BottomSheetFrame(
      title: l10n.songRestoreFinishingTitle,
      footer: SheetActions(
        children: [
          PillButton(label: l10n.chordsStop, style: PillButtonStyle.tonal, onPressed: null),
        ],
      ),
      child: _ProgressPart(
        text: l10n.songRestoreCheckingBody,
        // Nobody knows how long it takes; without animations the bar is full, as all songs are back.
        value: MediaQuery.disableAnimationsOf(context) ? 1 : null,
        note: l10n.songRestoreFinishingNote,
      ),
    );
  }
}

/// The words, the bar and a note of the running restore.
class _ProgressPart extends StatelessWidget {
  const _ProgressPart({required this.text, required this.value, required this.note});

  final String text;
  final double? value;
  final String note;

  static const double _barHeight = 6;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        child: Text(
          text,
          style: context.appText.rowTitle.copyWith(
            color: context.colors.onSurface,
            fontFeatures: AppFonts.tabularFigures,
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.md,
          AppSpacing.xl,
          AppSpacing.md,
        ),
        // [text] says how far it is.
        child: ExcludeSemantics(
          child: LinearProgressIndicator(
            value: value,
            minHeight: _barHeight,
            borderRadius: BorderRadius.circular(_barHeight / 2),
          ),
        ),
      ),
      BackupNote(note),
    ],
  );
}

class _NotAllBack extends StatelessWidget {
  const _NotAllBack(this.end);

  final SongRestoreEnd end;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final added = end.addedSongs ?? 0;
    return BottomSheetFrame(
      title: songRestoreMessage(l10n, SongsNotAllBack(end))!,
      subtitle: [
        switch (end) {
          SongRestoreNoRoom() => l10n.songRestoreFilledUpBody,
          SongRestoreFileGone() => l10n.songRestoreFileGoneBody,
          SongRestoreCutOff() => l10n.songRestoreCutOffBody,
          _ => l10n.songRestoreFailedBody,
        },
        if (added > 0) l10n.songRestoreAddedStay(added),
      ].join(' '),
      footer: SheetActions(
        children: [PillButton(label: l10n.backupOk, onPressed: () => Navigator.of(context).pop())],
      ),
      child: RestorePromiseCard(
        title: l10n.songRestorePlaylistsSafeTitle,
        body: l10n.songRestoreAgainBody,
      ),
    );
  }
}

class _Question extends ConsumerWidget {
  const _Question(this.waiting, {required this.clock});

  final PlaylistsWait waiting;
  final Clock clock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final viewModel = ref.read(songRestoreViewModelProvider.notifier);
    final document = waiting.document;
    return BottomSheetFrame(
      title: l10n.songRestoreWaitTitle,
      subtitle: document == null
          ? null
          : l10n.songRestoreWaitFrom(
              backupWhen(context, document.createdAt, clock.now(), isInSentence: true),
            ),
      footer: SheetActions(
        gap: AppSpacing.md,
        children: [
          PillButton(
            label: l10n.songRestoreNotNow,
            style: PillButtonStyle.tonal,
            onPressed: () => unawaited(saveOrTell(context, () => viewModel.dismiss(waiting))),
          ),
          PillButton(
            label: l10n.backupRestoreAction,
            icon: AppIcons.settingsBackupRestore,
            onPressed: () => unawaited(viewModel.finish()),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (document != null) RestoreWarning(document, hasSongs: true),
          const SizedBox(height: AppSpacing.sm),
          BackupNote(l10n.songRestoreNotNowNote),
        ],
      ),
    );
  }
}

class _NotFound extends ConsumerWidget {
  const _NotFound(this.missing);

  final RestoreMissesSongs missing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final viewModel = ref.read(songRestoreViewModelProvider.notifier);
    return BottomSheetFrame(
      title: l10n.songRestoreMissingTitle(missing.songs.length),
      subtitle: l10n.songRestoreMissingBody,
      footer: SheetActions(
        gap: AppSpacing.md,
        children: [
          PillButton(
            label: l10n.songRestoreAnyway,
            style: PillButtonStyle.tonal,
            onPressed: () => unawaited(viewModel.finish(without: missing)),
          ),
          PillButton(label: l10n.backupTryAgain, onPressed: () => unawaited(viewModel.finish())),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ShortList(rows: [for (final song in missing.songs) songRow(l10n, song.name)]),
          BackupNote(l10n.songRestoreMissingNote),
        ],
      ),
    );
  }
}

class _NotRestored extends ConsumerWidget {
  const _NotRestored(this.reason);

  final RestoreNotFinishedReason reason;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final viewModel = ref.read(songRestoreViewModelProvider.notifier);
    final needsAccess = reason == RestoreNotFinishedReason.noMusicAccess;
    return BottomSheetFrame(
      title: l10n.songRestoreNotFinishedTitle,
      subtitle: switch (reason) {
        RestoreNotFinishedReason.noMusicAccess => l10n.songRestoreNoAccessReason,
        RestoreNotFinishedReason.scanFailed => l10n.songRestoreScanReason,
        RestoreNotFinishedReason.backupUnreadable => l10n.songRestoreUnreadableReason,
        RestoreNotFinishedReason.notSaved => l10n.songRestoreNotSavedReason,
        // The view model waits for the songs instead.
        RestoreNotFinishedReason.songsStillComing => null,
      },
      footer: SheetActions(
        gap: AppSpacing.md,
        children: [
          PillButton(
            label: l10n.songRestoreLater,
            style: PillButtonStyle.tonal,
            onPressed: () => Navigator.of(context).pop(),
          ),
          PillButton(
            label: needsAccess ? l10n.onboardingAllowAccess : l10n.backupTryAgain,
            onPressed: () =>
                unawaited(needsAccess ? viewModel.allowAccessAndFinish() : viewModel.finish()),
          ),
        ],
      ),
      child: BackupNote(l10n.songRestoreStillThereNote),
    );
  }
}
