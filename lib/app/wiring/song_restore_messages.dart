import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/floating_message.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../features/settings/backup/full_backup_widgets.dart' show isAppInFront;
import '../../features/settings/backup/song_restore_sheet.dart';
import '../../features/settings/backup/song_restore_stage.dart';
import '../../features/settings/backup/song_restore_view_model.dart';
import '../../platform/providers.dart';
import 'app_navigation.dart';

/// How a restore with songs ended while its sheet and the Restore page do not show, and at the app's
/// start "Your songs are back. Restore your playlists too?". "Show" opens the sheet. Read once by the
/// main shell.
final songRestoreMessagesProvider = Provider<void>((ref) {
  if (!ref.read(songRestoreServiceProvider).isAvailable) return;
  final viewModel = ref.read(songRestoreViewModelProvider.notifier);

  /// Null when there is nothing to tell here and now.
  SongRestoreStage? stageToTell() {
    if (!ref.mounted || !isAppInFront()) return null;
    final stage = viewModel.stage;
    if (stage == null || stage.isBusy || viewModel.wasTold(stage)) return null;
    final isToldThere = viewModel.isSheetOpen || viewModel.isRestorePageOnShow;
    return stage.isOnlyMessage || !isToldThere ? stage : null;
  }

  Future<void> tell() async {
    // Not while a page is being built; an open sheet or the Restore page tells it first.
    await Future<void>.value();
    if (stageToTell() == null) return;
    final context = ref.read(rootNavigatorKeyProvider).currentContext;
    if (context == null || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    await allMessagesGone(messenger);
    final stage = stageToTell();
    if (stage == null || !messenger.mounted || !context.mounted) return;
    viewModel.claim(stage);
    final l10n = AppLocalizations.of(context);
    final shown = showAppSnackBarOn(
      messenger,
      message: songRestoreMessage(l10n, stage)!,
      action: stage.isOnlyMessage
          ? null
          : (
              label: l10n.fullBackupShow,
              onPressed: () {
                final here = ref.read(rootNavigatorKeyProvider).currentContext;
                if (here != null) unawaited(showSongRestoreSheet(here, viewModel));
              },
            ),
    );
    await shown.closed;
    if (stage.isOnlyMessage) await viewModel.seen(stage);
  }

  final lifecycle = AppLifecycleListener(onResume: () => unawaited(tell()));
  ref.onDispose(lifecycle.dispose);
  ref.listen(songRestoreViewModelProvider, (_, _) => unawaited(tell()), fireImmediately: true);
});
