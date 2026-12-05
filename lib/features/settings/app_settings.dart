import 'package:flutter/material.dart';
import 'package:music_player/core/theme/app_color_theme.dart';

/// When on-phone song analysis runs: asked in onboarding, changed in Settings › AI features
/// ("Start song analysis", "Analyse only while charging") and by Home's "Start now". lib/app
/// drives the analysis job from it.
enum AnalysisStart { now, onlyWhileCharging, notNow }

/// Every saved setting of milestone 1 (spec §6.24 defaults).
@immutable
class AppSettings {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.colorTheme = AppColorTheme.tonal,
    this.isAiEnabled = true,
    this.isOnboardingFinished = false,
    this.analysisStart = AnalysisStart.onlyWhileCharging,
  });

  final ThemeMode themeMode;
  final AppColorTheme colorTheme;

  /// The AI master switch (spec §6.1).
  final bool isAiEnabled;
  final bool isOnboardingFinished;
  final AnalysisStart analysisStart;

  static const _themeModeKey = 'themeMode';
  static const _colorThemeKey = 'colorTheme';
  static const _aiKey = 'aiEnabled';
  static const _onboardingKey = 'onboardingFinished';
  static const _analysisKey = 'analysisStart';

  /// Reads saved settings; a missing key or a value of the wrong type keeps the default.
  factory AppSettings.fromJson(Map<String, Object?> json) {
    const defaults = AppSettings();
    T? named<T extends Enum>(List<T> values, Object? name) =>
        values.where((value) => value.name == name).firstOrNull;
    final ai = json[_aiKey];
    final onboarding = json[_onboardingKey];
    return AppSettings(
      themeMode:
          named(ThemeMode.values, json[_themeModeKey]) ?? defaults.themeMode,
      colorTheme:
          named(AppColorTheme.values, json[_colorThemeKey]) ??
          defaults.colorTheme,
      isAiEnabled: ai is bool ? ai : defaults.isAiEnabled,
      isOnboardingFinished: onboarding is bool
          ? onboarding
          : defaults.isOnboardingFinished,
      analysisStart:
          named(AnalysisStart.values, json[_analysisKey]) ??
          defaults.analysisStart,
    );
  }

  Map<String, Object?> toJson() => {
    _themeModeKey: themeMode.name,
    _colorThemeKey: colorTheme.name,
    _aiKey: isAiEnabled,
    _onboardingKey: isOnboardingFinished,
    _analysisKey: analysisStart.name,
  };

  AppSettings copyWith({
    ThemeMode? themeMode,
    AppColorTheme? colorTheme,
    bool? isAiEnabled,
    bool? isOnboardingFinished,
    AnalysisStart? analysisStart,
  }) => AppSettings(
    themeMode: themeMode ?? this.themeMode,
    colorTheme: colorTheme ?? this.colorTheme,
    isAiEnabled: isAiEnabled ?? this.isAiEnabled,
    isOnboardingFinished: isOnboardingFinished ?? this.isOnboardingFinished,
    analysisStart: analysisStart ?? this.analysisStart,
  );

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.themeMode == themeMode &&
      other.colorTheme == colorTheme &&
      other.isAiEnabled == isAiEnabled &&
      other.isOnboardingFinished == isOnboardingFinished &&
      other.analysisStart == analysisStart;

  @override
  int get hashCode => Object.hash(
    themeMode,
    colorTheme,
    isAiEnabled,
    isOnboardingFinished,
    analysisStart,
  );
}
