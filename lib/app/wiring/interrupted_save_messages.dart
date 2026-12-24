import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../platform/providers.dart';
import 'app_navigation.dart';

/// A .zip export or a new song file that the app's end cut off: Kotlin deletes the half file, and the
/// user is told once. The second message waits until the first is gone, and is only then taken from
/// Kotlin, so closing the app in between does not lose it. Read once by the main shell.
final interruptedSaveMessagesProvider = Provider<void>((ref) {
  Future<void> tell(
    Future<String?> Function() takeInterrupted,
    String Function(AppLocalizations l10n, String name) messageOf,
  ) async {
    final String? name;
    try {
      name = await takeInterrupted();
    } catch (error, stack) {
      // Never in the way of the app's start; the next start tries again.
      debugPrint('Could not look for an interrupted save: $error\n$stack');
      return;
    }
    if (name == null || !ref.mounted) return;
    final context = ref.read(rootNavigatorKeyProvider).currentContext;
    if (context == null || !context.mounted) return;
    await showAppSnackBar(context, message: messageOf(AppLocalizations.of(context), name)).closed;
  }

  Future<void> tellBoth() async {
    await tell(
      () => ref.read(songZipServiceProvider).takeInterrupted(),
      (l10n, name) => l10n.exportZipInterrupted(name),
    );
    if (!ref.mounted) return;
    await tell(
      () => ref.read(songFileServiceProvider).takeInterrupted(),
      (l10n, name) => l10n.songFileInterrupted(name),
    );
  }

  unawaited(tellBoth());
});
