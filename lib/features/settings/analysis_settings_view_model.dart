import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../platform/providers.dart';
import 'app_settings.dart';
import 'app_settings_view_model.dart';

/// Settings › AI features' song analysis rows (design item 10).
///
/// "Analyse only while charging" shows [AppSettings.analysisStart]: on for
/// [AnalysisStart.onlyWhileCharging], off for [AnalysisStart.now]. A user who chose "Not now"
/// can still flip it: then it only picks what "Start song analysis" will use (prototype
/// `addRows`, "Not now" keeps its own switch value). That choice is the state here: on, like the
/// setup's default, and kept until the app closes.
final analysisSettingsProvider = NotifierProvider<AnalysisSettingsViewModel, bool>(
  AnalysisSettingsViewModel.new,
);

class AnalysisSettingsViewModel extends Notifier<bool> {
  @override
  bool build() => true;

  AppSettingsViewModel get _settings => ref.read(appSettingsProvider.notifier);

  /// Whether "Analyse only while charging" shows on.
  bool isChargingOnly(AnalysisStart analysisStart) => switch (analysisStart) {
    AnalysisStart.onlyWhileCharging => true,
    AnalysisStart.now => false,
    AnalysisStart.notNow => state,
  };

  Future<void> setChargingOnly(bool isOn) {
    if (ref.read(appSettingsProvider).analysisStart == AnalysisStart.notNow) {
      state = isOn;
      return Future.value();
    }
    return _settings.setAnalysisStart(isOn ? AnalysisStart.onlyWhileCharging : AnalysisStart.now);
  }

  /// "Start song analysis" for a user who chose "Not now": follows the charging switch. Returns
  /// the new choice, for the snackbar.
  Future<AnalysisStart> start() async {
    final next = state ? AnalysisStart.onlyWhileCharging : AnalysisStart.now;
    await _settings.setAnalysisStart(next);
    await _askNotifications();
    return next;
  }

  /// The AI switch: turning it on starts song analysis again unless the user chose "Not now".
  Future<void> setAiEnabled(bool isOn) async {
    await _settings.setAiEnabled(isOn);
    if (isOn && ref.read(appSettingsProvider).analysisStart != AnalysisStart.notNow) {
      await _askNotifications();
    }
  }

  /// Asks Android 13+ for notifications, as setup does when analysis is turned on: its progress
  /// shows as a notification. Android shows nothing when it is already allowed.
  Future<void> _askNotifications() =>
      ref.read(libraryServiceProvider).requestNotificationPermission();

  /// Undo of [start].
  Future<void> undoStart() => _settings.setAnalysisStart(AnalysisStart.notNow);
}
