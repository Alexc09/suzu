import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/bottom_sheet_frame.dart';
import '../../../core/widgets/own_route.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/sheet_lock.dart';
import '../../../core/widgets/undo_snackbar.dart';
import '../../../data/backup/backup_service.dart';
import '../../../platform/song_restore_service.dart';
import 'backup_wording.dart';
import 'restore_actions.dart';
import 'restore_flow.dart';
import 'restore_sheets.dart';
import 'song_restore_sheet.dart';
import 'song_restore_view_model.dart';
import 'song_restore_wiring.dart';

/// "Restore this backup?" for a backup with songs, up to its end or until the sheet is closed. Answers
/// only when the backup was restored without its songs; a null outcome then says that it failed.
Future<({RestoreOutcome? outcome})?> runSongRestoreFlow(
  BuildContext context,
  WidgetRef ref,
  RestoreWithSongs opening,
) async {
  final actions = ref.read(restoreActionsProvider);
  final restores = ref.read(songRestoresProvider);
  Future<RestoreOutcome?>? withoutSongs;
  await whileSongRestoreSheetIsOpen(
    context,
    ref.read(songRestoreViewModelProvider.notifier),
    () => showAppBottomSheet<RestoreDoneAction>(
      context: context,
      builder: (_) => _RestoreWithSongsSheet(
        opening: opening,
        onWithoutSongs: () =>
            withoutSongs = restoreOrNull(() => actions.restore(opening.picked.document)),
      ),
    ),
  );
  restores.close(opening.picked);
  return withoutSongs == null ? null : (outcome: await withoutSongs);
}

enum _Step { question, noRoom, restore }

/// One sheet from the question to the result.
class _RestoreWithSongsSheet extends ConsumerStatefulWidget {
  const _RestoreWithSongsSheet({required this.opening, required this.onWithoutSongs});

  final RestoreWithSongs opening;
  final Future<void> Function() onWithoutSongs;

  @override
  ConsumerState<_RestoreWithSongsSheet> createState() => _RestoreWithSongsSheetState();
}

class _RestoreWithSongsSheetState extends ConsumerState<_RestoreWithSongsSheet> {
  _Step _step = _Step.question;

  /// The question closes the sheet when its button is done, unless [step] has taken its place by then.
  Future<void> _go(_Step step) async {
    setState(() => _step = step);
    await WidgetsBinding.instance.endOfFrame;
  }

  Future<void> _restore() async {
    final RestoreWithSongs(:picked, :fileName) = widget.opening;
    final counts = picked.content.counts;
    if (!picked.canRestoreSongs) return widget.onWithoutSongs();
    if (counts.toAdd > 0 && !counts.hasRoom) return _go(_Step.noRoom);
    final messenger = ScaffoldMessenger.of(Navigator.of(context, rootNavigator: true).context);
    final l10n = AppLocalizations.of(context);
    String? problem;
    try {
      final isStarted = await ref
          .read(songRestoreViewModelProvider.notifier)
          .start(picked, fileName: fileName);
      if (!isStarted) problem = l10n.songRestoreBusySnack;
    } on SongRestoreException catch (error) {
      debugPrint('Could not start the restore: $error');
      problem = l10n.backupRestoreFailedSnack;
    }
    if (problem == null) {
      if (mounted) await _go(_Step.restore);
    } else if (messenger.mounted) {
      showAppSnackBarOn(messenger, message: problem);
    }
  }

  @override
  Widget build(BuildContext context) {
    final opening = widget.opening;
    return switch (_step) {
      _Step.question => RestoreConfirmSheet(
        document: opening.picked.document,
        fileName: opening.fileName,
        madeAt: opening.madeAt,
        clock: ref.watch(clockProvider),
        songs: opening.picked,
        onRestore: _restore,
      ),
      _Step.noRoom => _NoRoomSheet(
        counts: opening.picked.content.counts,
        onWithoutSongs: widget.onWithoutSongs,
      ),
      _Step.restore => const SongRestoreSheet(),
    };
  }
}

/// "Not enough room for the songs": nothing has started yet.
class _NoRoomSheet extends StatefulWidget {
  const _NoRoomSheet({required this.counts, required this.onWithoutSongs});

  final SongRestoreCounts counts;
  final Future<void> Function() onWithoutSongs;

  @override
  State<_NoRoomSheet> createState() => _NoRoomSheetState();
}

class _NoRoomSheetState extends State<_NoRoomSheet> {
  bool _isRestoring = false;

  Future<void> _restore() async {
    setState(() => _isRestoring = true);
    await widget.onWithoutSongs();
    if (mounted) takeOutOwnRoute<RestoreDoneAction>(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final needed = backupSize(l10n, widget.counts.neededBytes);
    return SheetLock(
      isLocked: _isRestoring,
      child: BottomSheetFrame(
        title: l10n.songRestoreNoRoomTitle,
        subtitle: switch (widget.counts.freeBytes) {
          final free? => l10n.songRestoreNoRoomBody(needed, backupSize(l10n, free)),
          null => l10n.songRestoreNoRoomUnknownBody(needed),
        },
        footer: SheetActions(
          gap: AppSpacing.md,
          children: [
            PillButton(
              label: l10n.backupCancel,
              style: PillButtonStyle.tonal,
              onPressed: _isRestoring ? null : () => Navigator.of(context).pop(),
            ),
            PillButton(
              label: _isRestoring ? l10n.backupRestoring : l10n.songRestoreWithoutSongs,
              onPressed: _isRestoring ? null : _restore,
            ),
          ],
        ),
        child: RestorePromiseCard(
          title: l10n.backupNothingChangedTitle,
          body: l10n.backupNothingChangedBody,
        ),
      ),
    );
  }
}

/// "Save this file to your phone first".
class RestoreFromCloudSheet extends StatelessWidget {
  const RestoreFromCloudSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BottomSheetFrame(
      title: l10n.songRestoreCloudTitle,
      subtitle: l10n.songRestoreCloudBody,
      footer: SheetActions(
        children: [PillButton(label: l10n.backupOk, onPressed: () => Navigator.of(context).pop())],
      ),
      child: RestorePromiseCard(
        title: l10n.backupNothingChangedTitle,
        body: l10n.backupNothingChangedBody,
      ),
    );
  }
}

/// Whether the app may see the phone's music now.
Future<bool> askForMusicAccess(BuildContext context, SongRestoreViewModel viewModel) async {
  final isAllowed = await showAppBottomSheet<bool>(
    context: context,
    builder: (_) => const _MusicAccessSheet(),
  );
  return (isAllowed ?? false) && await viewModel.allowAccess();
}

class _MusicAccessSheet extends StatelessWidget {
  const _MusicAccessSheet();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BottomSheetFrame(
      title: l10n.songRestoreAccessTitle,
      subtitle: l10n.songRestoreAccessBody,
      footer: SheetActions(
        gap: AppSpacing.md,
        children: [
          PillButton(
            label: l10n.backupCancel,
            style: PillButtonStyle.tonal,
            onPressed: () => Navigator.of(context).pop(false),
          ),
          PillButton(
            label: l10n.onboardingAllowAccess,
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
      child: RestorePromiseCard(
        title: l10n.backupNothingChangedTitle,
        body: l10n.backupNothingChangedBody,
      ),
    );
  }
}
