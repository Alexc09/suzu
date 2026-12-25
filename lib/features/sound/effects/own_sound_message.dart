import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  final place = messagePlaceOf(context);
  try {
    await ref.read(effectsProvider.notifier).stored;
  } on Exception catch (error) {
    debugPrint('Could not save the own sounds: $error');
    // Its own write fails too; what counts is that the app shows what is on the disk.
    undo().ignore();
    final l10n = place.l10n;
    if (l10n != null) place.show(message: l10n.saveFailed);
    return;
  }
  if (place.l10n != null) place.show(message: message, onUndo: undo);
}
