import 'dart:async';

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/save_or_tell.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../data/analysis/analysis_running.dart';
import '../../data/providers.dart';
import 'analysis_settings_view_model.dart';
import 'app_settings.dart';
import 'app_settings_view_model.dart';
import 'settings_parts.dart';

/// What the Re-analyse sheet counts: songs it analyses again and songs with tag fixes of their
/// own.
typedef ReanalyseCounts = ({int songCount, int fixCount});

final reanalyseCountsProvider = FutureProvider.autoDispose<ReanalyseCounts>((ref) async {
  final db = ref.watch(databaseProvider);
  final changes = db
      .tableUpdates(
        TableUpdateQuery.onAllTables([db.songs, db.songAnalysis, db.labelFixes, db.tagFamilyFixes]),
      )
      .listen((_) => ref.invalidateSelf());
  ref.onDispose(() => unawaited(changes.cancel()));
  return (
    songCount: await ref.watch(analysisControlsProvider).reanalysableSongCount(),
    fixCount: await db.analysisQueries.songsWithTagFixesCount(),
  );
});

/// Settings › AI features › "Re-analyse library" (design `openReanalyse`,
/// tonal-settings.js:127-140): asks first, then starts and shows a message with Cancel.
Future<void> confirmReanalyse(BuildContext context, WidgetRef ref) async {
  final isConfirmed = await showAppBottomSheet<bool>(
    context: context,
    builder: (_) => const ReanalyseSheet(),
  );
  if (isConfirmed != true || !context.mounted) return;
  final l10n = AppLocalizations.of(context);
  // The message and its Cancel outlive the page.
  final hostContext = Navigator.of(context).context;
  final controls = ref.read(analysisControlsProvider);
  // A user who chose "Not now" at setup starts analysis as "Start song analysis" would.
  final analysisSettings = ref.read(analysisSettingsProvider.notifier);
  final wasNotNow = ref.read(appSettingsProvider).analysisStart == AnalysisStart.notNow;
  if (wasNotNow) await analysisSettings.start();
  if (!hostContext.mounted) return;
  final hasEndedPause = await saveOrTell(hostContext, controls.reanalyseAll);
  if (hasEndedPause == null) {
    if (wasNotNow) await analysisSettings.undoStart();
    return;
  }
  if (!hostContext.mounted) return;
  showAppSnackBar(
    hostContext,
    message: l10n.settingsReanalyseStarted,
    action: (
      label: l10n.settingsReanalyseStop,
      onPressed: () async {
        // First, so nothing is queued again.
        if (wasNotNow) await analysisSettings.undoStart();
        await controls.stopReanalysis(isPausedAgain: hasEndedPause);
        if (hostContext.mounted) {
          showAppSnackBar(hostContext, message: l10n.settingsReanalyseStopped);
        }
      },
    ),
  );
}

/// "Re-analyse your library?": three facts, Cancel and Re-analyse. Pops true on Re-analyse.
class ReanalyseSheet extends ConsumerWidget {
  const ReanalyseSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final counts = ref.watch(reanalyseCountsProvider).value;
    // The library can get empty while the sheet is open.
    final hasNoSongs = counts?.songCount == 0;
    final analysisStart = ref.watch(appSettingsProvider.select((s) => s.analysisStart));
    ref.watch(analysisSettingsProvider);
    final isChargingOnly = ref
        .read(analysisSettingsProvider.notifier)
        .isChargingOnly(analysisStart);
    return BottomSheetFrame(
      title: l10n.settingsReanalyseTitle,
      subtitle: counts == null || hasNoSongs ? null : l10n.settingsReanalyseBody(counts.songCount),
      footer: SheetActions(
        gap: AppSpacing.md,
        children: [
          PillButton(
            label: l10n.settingsReanalyseCancel,
            style: PillButtonStyle.tonal,
            onPressed: () => Navigator.of(context).pop(false),
          ),
          PillButton(
            label: l10n.settingsReanalyseConfirm,
            icon: AppIcons.restartAlt,
            onPressed: hasNoSongs ? null : () => Navigator.of(context).pop(true),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SettingsInfoCard(
            facts: [
              (
                icon: AppIcons.schedule,
                title: l10n.settingsReanalyseFactTime,
                text: l10n.settingsReanalyseFactTimeText,
              ),
              (
                icon: isChargingOnly ? AppIcons.batteryChargingFull : AppIcons.playCircle,
                title: l10n.settingsReanalyseFactBackground,
                text: isChargingOnly
                    ? l10n.settingsReanalyseFactBackgroundCharging
                    : l10n.settingsReanalyseFactBackgroundText,
              ),
              (
                icon: AppIcons.verifiedUser,
                title: l10n.settingsReanalyseFactFixes,
                text: l10n.settingsReanalyseFactFixesText(counts?.fixCount ?? 0),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
