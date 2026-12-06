import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_theme.dart';

import 'library_scan_service.dart';
import 'library_scan_state.dart';
import 'library_scan_view_model.dart';

/// The words for a scan state, shared by every place that shows one. [formatTime] writes the
/// time a scan finished ("14:29").
String libraryScanStatusText(
  AppLocalizations l10n,
  LibraryScanState state, {
  required String Function(DateTime) formatTime,
}) => switch (state) {
  LibraryScanRunning(phase: LibraryScanPhase.findingSongs) => l10n.libraryScanFindingSongs,
  LibraryScanRunning(phase: LibraryScanPhase.savingChanges) => l10n.libraryScanSavingChanges,
  LibraryScanFinished(:final outcome) when outcome.hasChanges => l10n.libraryScanChanged(
    outcome.songCount,
  ),
  LibraryScanFinished(:final outcome, :final finishedAt) => l10n.libraryScanNoChanges(
    outcome.songCount,
    formatTime(finishedAt),
  ),
  LibraryScanAccessLost() => l10n.libraryScanAccessLostTitle,
  LibraryScanFailed() => l10n.libraryScanFailed,
  LibraryScanIdle(:final songCount) =>
    songCount == null ? '' : l10n.libraryScanSongsFound(songCount),
};

/// "14:29" or "2:29 PM", as the phone's clock shows times.
String formatClockTime(BuildContext context, DateTime time) =>
    MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(time),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );

/// One line under the Rescan button: what the scan is doing, with a thin bar while it runs.
/// Announced to screen readers as it changes.
class LibraryScanStatusLine extends ConsumerWidget {
  const LibraryScanStatusLine({super.key, this.showsIdle = true});

  /// False hides the line until a scan has run (the Music folders page shows its own count).
  final bool showsIdle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(libraryScanProvider);
    if (!showsIdle && state is LibraryScanIdle) return const SizedBox.shrink();
    final text = libraryScanStatusText(
      AppLocalizations.of(context),
      state,
      formatTime: (time) => formatClockTime(context, time),
    );
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.textSide),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              text,
              style: context.appText.note.copyWith(
                color: state is LibraryScanFailed ? colors.error : colors.onSurfaceVariant,
              ),
            ),
          ),
          if (state is LibraryScanRunning) ...[
            const SizedBox(height: 6),
            const LinearProgressIndicator(),
          ],
        ],
      ),
    );
  }
}
