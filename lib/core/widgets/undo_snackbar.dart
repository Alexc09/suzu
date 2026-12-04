import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_motion.dart';

/// Shows the design's snackbar (spec §2, §6.23): `inverseSurface`, radius 8, 4 s, with an
/// optional action ("Undo" by default) in `inversePrimary`. It floats above the bottom bar,
/// so it sits above the mini player. Replaces any snackbar already showing.
ScaffoldFeatureController<SnackBar, SnackBarClosedReason> showAppSnackBar(
  BuildContext context, {
  required String message,
  VoidCallback? onUndo,
  String? actionLabel,
}) {
  final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
  final label = actionLabel ?? AppLocalizations.of(context).undo;
  return messenger.showSnackBar(
    SnackBar(
      content: Text(message),
      duration: AppMotion.snackbarVisible,
      action: onUndo == null ? null : SnackBarAction(label: label, onPressed: onUndo),
    ),
  );
}
