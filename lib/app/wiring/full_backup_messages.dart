import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/floating_message.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../features/settings/backup/backup_page.dart';
import '../../features/settings/backup/full_backup_view_model.dart';
import '../../features/settings/backup/full_backup_widgets.dart';
import '../../platform/full_backup_service.dart';
import '../../platform/providers.dart';
import 'app_navigation.dart';

/// How a backup with all songs ended while the Backup page does not show, also when the app's end cut
/// it off (Android finds that out a moment after the start). An end with more to it than the message
/// has a "Show" button, and is told again at the next start until the Backup page was open. Read once
/// by the main shell.
final fullBackupMessagesProvider = Provider<void>((ref) {
  if (!ref.read(fullBackupServiceProvider).isAvailable) return;
  final viewModel = ref.read(fullBackupViewModelProvider.notifier);

  /// Null when there is nothing to tell here and now.
  FullBackupEnd? endToTell() {
    if (!ref.mounted || !isAppInFront() || viewModel.pagePlace == BackupPagePlace.onShow) {
      return null;
    }
    final end = ref.read(fullBackupViewModelProvider).end;
    return end == null || viewModel.wasTold(end) ? null : end;
  }

  Future<void> tell() async {
    // Not while a page is being built.
    await Future<void>.value();
    if (endToTell() == null) return;
    final context = ref.read(rootNavigatorKeyProvider).currentContext;
    if (context == null || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    await allMessagesGone(messenger);
    final end = endToTell();
    if (end == null || !messenger.mounted || !context.mounted) return;
    viewModel.claimMessage(end);
    final l10n = AppLocalizations.of(context);
    final isAllTold = isToldByMessage(end);
    final shown = showAppSnackBarOn(
      messenger,
      message: fullBackupEndMessage(l10n, end),
      // Under a page that covers it, the Backup page is open already.
      action: isAllTold || viewModel.pagePlace == BackupPagePlace.covered
          ? null
          : (
              label: l10n.fullBackupShow,
              onPressed: () => unawaited(
                ref
                    .read(rootNavigatorKeyProvider)
                    .currentState
                    ?.push(MaterialPageRoute<void>(builder: (_) => const BackupPage())),
              ),
            ),
    );
    await shown.closed;
    if (isAllTold) await viewModel.forget(end);
  }

  final lifecycle = AppLifecycleListener(onResume: () => unawaited(tell()));
  ref.onDispose(lifecycle.dispose);
  ref.listen(
    fullBackupViewModelProvider.select((state) => (state.end, state.givenBackCount)),
    (_, _) => unawaited(tell()),
    fireImmediately: true,
  );
});
