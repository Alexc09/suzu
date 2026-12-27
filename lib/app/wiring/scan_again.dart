import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../features/library_scan/library_scan_service.dart' show LibraryScanOutcome;
import '../../features/library_scan/library_scan_state.dart';
import '../../features/library_scan/library_scan_view_model.dart';

/// "Scan again" in an empty library and "Rescan library" in the Library's menu: says that the scan
/// runs, and at its end how many new songs it found, or why there is still no music.
Future<void> scanAgainWithMessages(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final container = ProviderScope.containerOf(context, listen: false);
  final scans = container.read(libraryScanProvider.notifier);
  showAppSnackBarOn(messenger, message: l10n.topBarRescanStarted);
  await scans.scan();
  // The button that was tapped may be gone by now; the message is not part of its page.
  if (!messenger.mounted) return;
  switch (container.read(libraryScanProvider)) {
    case LibraryScanFinished(:final outcome):
      _sayWhatIsNew(messenger, l10n, outcome);
    case LibraryScanAccessLost():
      showAppSnackBarOn(
        messenger,
        message: l10n.libraryScanAccessLostTitle,
        action: (label: l10n.libraryScanTurnBackOn, onPressed: scans.turnAccessBackOn),
      );
    case LibraryScanFailed():
      showAppSnackBarOn(messenger, message: l10n.libraryScanFailed);
    case LibraryScanRunning() || LibraryScanIdle():
      return;
  }
}

/// Settings › Rescan library: its row says that the scan runs and why it failed, so only the new
/// songs get a message. While music access is off, the row turns it back on.
Future<void> rescanFromSettings(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final container = ProviderScope.containerOf(context, listen: false);
  final scans = container.read(libraryScanProvider.notifier);
  if (container.read(libraryScanProvider) is LibraryScanAccessLost) {
    await scans.turnAccessBackOn();
    return;
  }
  await scans.scan();
  if (!messenger.mounted) return;
  if (container.read(libraryScanProvider) case LibraryScanFinished(:final outcome)) {
    _sayWhatIsNew(messenger, l10n, outcome);
  }
}

void _sayWhatIsNew(
  ScaffoldMessengerState messenger,
  AppLocalizations l10n,
  LibraryScanOutcome outcome,
) => showAppSnackBarOn(
  messenger,
  message: outcome.songCount == 0
      ? l10n.libraryScanSongsFound(0)
      : l10n.libraryScanNewSongs(outcome.report.addedCount),
);

/// For `isMusicStillLoadingProvider`: until the first check of the music folders has ended, an empty
/// library may only not be filled yet; and a finished scan can know songs that the pages read a
/// moment later.
bool isMusicStillLoading(Ref ref) => switch (ref.watch(libraryScanProvider)) {
  LibraryScanRunning() => !ref.read(libraryScanProvider.notifier).hasCheckedFolders,
  LibraryScanFinished(:final outcome) => outcome.songCount > 0,
  LibraryScanIdle() || LibraryScanAccessLost() || LibraryScanFailed() => false,
};
