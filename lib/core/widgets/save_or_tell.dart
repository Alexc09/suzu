import 'package:flutter/material.dart';

import 'sheet_message.dart';
import 'undo_snackbar.dart';

/// Runs [save] and returns what it gives. When it fails, as on a full phone, says so over the sheet or
/// on the page of [context], also when that has closed by then, and returns null.
Future<T?> saveOrTell<T extends Object>(BuildContext context, Future<T> Function() save) =>
    saveOrTellAt(messagePlaceOf(context), save);

/// As [saveOrTell], for a page whose sheet or bar is gone by then.
Future<T?> saveOrTellOn<T extends Object>(
  ScaffoldMessengerState messenger,
  Future<T> Function() save,
) => saveOrTellAt(PageMessagePlace(messenger), save);

/// As [saveOrTell], for a widget that can be gone by then: its [place] was taken before the wait.
Future<T?> saveOrTellAt<T extends Object>(MessagePlace place, Future<T> Function() save) async {
  try {
    return await save();
  } on Exception catch (error) {
    debugPrint('Could not save: $error');
    final l10n = place.l10n;
    if (l10n != null) place.show(message: l10n.saveFailed);
    return null;
  }
}

/// For a change of the sound that plays on though it could not be saved. A message that shows now, as
/// one with Undo for the same change, keeps its time first.
void tellSoundNotSaved(MessagePlace place) {
  final l10n = place.l10n;
  if (l10n != null) place.show(message: l10n.soundSaveFailed, waits: true);
}
