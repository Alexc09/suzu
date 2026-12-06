import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_motion.dart';

/// Shows the design's snackbar (spec §2, §6.23): `inverseSurface`, radius 8, 4 s, with an
/// optional action ("Undo" by default) in `inversePrimary`. It floats above the bottom bar,
/// so it sits above the mini player. Replaces any snackbar already showing.
///
/// It hides after 4 s even with an action: Flutter keeps a snackbar with an action on screen
/// until tapped unless `persist` is false. With a screen reader on it stays, so there is time to
/// reach the action (as the delete Undo does).
ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showAppSnackBar(
  BuildContext context, {
  required String message,
  VoidCallback? onUndo,
  String? actionLabel,
}) {
  final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
  final label = actionLabel ?? AppLocalizations.of(context).undo;
  final hasAction = onUndo != null;
  return messenger.showSnackBar(
    SnackBar(
      content: Text(message),
      duration: AppMotion.snackbarVisible,
      persist: hasAction && MediaQuery.accessibleNavigationOf(context),
      action: onUndo == null ? null : SnackBarAction(label: label, onPressed: onUndo),
    ),
  );
}
