import 'package:flutter/widgets.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/undo_snackbar.dart';

/// Runs [undo], which gives a playlist its [oldName] back. When it returns false, another playlist
/// has taken that name since: a message on [hostContext] says so.
Future<void> undoUnlessNameTaken(
  BuildContext hostContext,
  String oldName,
  Future<bool> Function() undo,
) async {
  final isUndone = await undo();
  if (isUndone || !hostContext.mounted) return;
  showAppSnackBar(
    hostContext,
    message: AppLocalizations.of(hostContext).playlistsUndoNameTaken(oldName),
  );
}
