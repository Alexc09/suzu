import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/widgets/sheet_message.dart';
import '../../../data/sound/effects_controller.dart';
import '../../../data/sound/own_sounds.dart';

/// Says [message] with Undo once "Your sounds" are on the disk. When they could not be written, takes
/// the change back and says that instead: the sound would be gone after a restart.
Future<void> showOwnSoundMessage(
  BuildContext context,
  WidgetRef ref, {
  required String message,
  required UndoChange undo,
}) async {
  // The row or step of [context] closes meanwhile.
  final host = messageHostOf(context);
  try {
    await ref.read(effectsProvider.notifier).stored;
  } on Exception catch (error) {
    debugPrint('Could not save the own sounds: $error');
    undo();
    if (host.mounted) {
      showSnackBarOverSheet(host, message: AppLocalizations.of(host).saveFailed);
    }
    return;
  }
  if (host.mounted) showSnackBarOverSheet(host, message: message, onUndo: undo);
}
