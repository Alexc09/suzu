import 'package:flutter/foundation.dart';

/// Saves how a page looks (an order, a folded row, the last tab) without a word when that fails, as
/// on a full phone: the choice stays as tapped, and the next change of a setting saves it too.
/// [what] is for the log.
Future<void> saveQuietly(String what, Future<void> Function() save) async {
  try {
    await save();
  } on Exception catch (error) {
    debugPrint('Could not save $what: $error');
  }
}
