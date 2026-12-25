import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import 'sheet_message.dart';
import 'undo_snackbar.dart';

/// Runs [save] and returns what it gives. When it fails, as on a full phone, says so on the page or the
/// sheet of [context] and returns null.
Future<T?> saveOrTell<T extends Object>(BuildContext context, Future<T> Function() save) =>
    _saveOr(save, () {
      if (!context.mounted) return;
      showSnackBarOverSheet(context, message: AppLocalizations.of(context).saveFailed);
    });

/// As [saveOrTell], for a page whose sheet or bar is gone by then.
Future<T?> saveOrTellOn<T extends Object>(
  ScaffoldMessengerState messenger,
  Future<T> Function() save,
) => _saveOr(save, () {
  if (!messenger.mounted) return;
  showAppSnackBarOn(messenger, message: AppLocalizations.of(messenger.context).saveFailed);
});

Future<T?> _saveOr<T extends Object>(Future<T> Function() save, VoidCallback tell) async {
  try {
    return await save();
  } on Exception catch (error) {
    debugPrint('Could not save: $error');
    tell();
    return null;
  }
}
