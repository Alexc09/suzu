import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_icons.dart';
import '../../core/widgets/analysis_indicator.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/settings_group.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../data/analysis/analysis_running.dart';
import 'analysis_settings_view_model.dart';
import 'app_settings.dart';
import 'app_settings_view_model.dart';

/// The AI master switch's subtitle while it is on (prototype `tonal-dev.js` `analysisText`):
/// "212 of 646 songs analysed" with the time left on a second line, "Paused · waiting for
/// charging", "All 646 songs analysed" or "212 of 646 songs analysed · not running".
String aiOnSubtitle(AppLocalizations l10n, AnalysisProgress? progress) {
  if (progress == null) return l10n.settingsAiOnSubtitle;
  final done = progress.analysedCount;
  final total = progress.songCount;
  return switch (progress.activity) {
    AnalysisActivity.running => [
      analysisHeadline(l10n, AnalysisIndicatorState.running, analysedCount: done, songCount: total),
      analysisTimeLeft(l10n, progress.minutesLeft),
    ].join('\n'),
    AnalysisActivity.waitingForCharging => l10n.analysisWaitingForCharging,
    AnalysisActivity.notRunning => l10n.settingsAiNotRunning(done, total),
    // No songs yet: nothing to count.
    AnalysisActivity.done when total == 0 => l10n.settingsAiOnSubtitle,
    AnalysisActivity.done => l10n.settingsAiAllAnalysed(total),
  };
}

/// The song analysis rows under the AI master switch (design item 10), shown while it is on:
/// "Start song analysis" for a user who chose "Not now", "Analyse only while charging", and
/// "Pause song analysis" / "Song analysis is paused". Rows of the AI features group, so the
/// group draws its dividers between them.
List<Widget> analysisSettingsRows(BuildContext context, WidgetRef ref) {
  final l10n = AppLocalizations.of(context);
  final analysisStart = ref.watch(appSettingsProvider.select((settings) => settings.analysisStart));
  ref.watch(analysisSettingsProvider);
  final analysisSettings = ref.read(analysisSettingsProvider.notifier);
  final progress = ref.watch(analysisProgressProvider).value;
  final notAnalysedCount = progress == null ? 0 : progress.songCount - progress.analysedCount;
  final controls = ref.read(analysisControlsProvider);
  return [
    if (analysisStart == AnalysisStart.notNow && notAnalysedCount > 0)
      OptionRow(
        icon: AppIcons.playCircle,
        title: l10n.settingsAnalysisStart,
        subtitle: l10n.settingsAnalysisStartSubtitle(notAnalysedCount),
        trailing: PillButton(
          label: l10n.settingsAnalysisStartButton,
          style: PillButtonStyle.tonal,
          isSmall: true,
          onPressed: () => _start(context, analysisSettings),
        ),
      ),
    SettingsSwitchRow(
      icon: AppIcons.batteryChargingFull,
      title: l10n.settingsAnalysisChargingOnly,
      value: analysisSettings.isChargingOnly(analysisStart),
      onChanged: analysisSettings.setChargingOnly,
    ),
    if (progress != null && progress.isPausedByUser)
      OptionRow(
        icon: AppIcons.pauseCircle,
        title: l10n.settingsAnalysisPaused,
        subtitle: l10n.settingsAnalysisNotAnalysedYet(notAnalysedCount),
        trailing: PillButton(
          label: l10n.settingsAnalysisResume,
          style: PillButtonStyle.tonal,
          isSmall: true,
          onPressed: controls.resume,
        ),
      )
    else if (progress != null && progress.isActive)
      OptionRow(
        icon: AppIcons.pauseCircle,
        title: l10n.settingsAnalysisPause,
        trailing: PillButton(
          label: l10n.settingsAnalysisPauseButton,
          style: PillButtonStyle.tonal,
          isSmall: true,
          onPressed: controls.pause,
        ),
      ),
  ];
}

Future<void> _start(BuildContext context, AnalysisSettingsViewModel analysisSettings) async {
  final l10n = AppLocalizations.of(context);
  final started = await analysisSettings.start();
  if (!context.mounted) return;
  showAppSnackBar(
    context,
    message: started == AnalysisStart.onlyWhileCharging
        ? l10n.settingsAnalysisStartsWhenCharging
        : l10n.settingsAnalysisStarted,
    onUndo: analysisSettings.undoStart,
  );
}
