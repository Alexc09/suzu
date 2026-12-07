import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../platform/providers.dart';
import 'app_navigation.dart';

/// A .zip export that the app's end cut off: Kotlin deletes the half file, and the user is told
/// once. Read once by the main shell.
final interruptedZipMessageProvider = Provider<void>((ref) {
  Future<void> tell() async {
    final String? name;
    try {
      name = await ref.read(songZipServiceProvider).takeInterrupted();
    } catch (error, stack) {
      // Never in the way of the app's start; the next start tries again.
      debugPrint('Could not look for an interrupted export: $error\n$stack');
      return;
    }
    if (name == null || !ref.mounted) return;
    final context = ref.read(rootNavigatorKeyProvider).currentContext;
    if (context == null || !context.mounted) return;
    showAppSnackBar(context, message: AppLocalizations.of(context).exportZipInterrupted(name));
  }

  unawaited(tell());
});
