import 'package:flutter/material.dart';
import 'package:music_player/core/theme/app_color_theme.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';

/// When on-phone song analysis runs: asked in onboarding, changed in Settings › AI features
/// ("Start song analysis", "Analyse only while charging") and by Home's "Start now". lib/app
/// drives the analysis job from it.
enum AnalysisStart { now, onlyWhileCharging, notNow }

/// Every saved setting of milestone 1 (spec §6.24 defaults).
@immutable
class AppSettings {
  const AppSettings({
    this.theme = AppThemeChoice.system,
    this.colorTheme = AppColorTheme.tonal,
    this.isAiEnabled = true,
    this.isOnboardingFinished = false,
    this.analysisStart = AnalysisStart.onlyWhileCharging,
    this.appLanguage,
  });

  /// Light, Dark, AMOLED black or Follow system.
  final AppThemeChoice theme;
  final AppColorTheme colorTheme;

  /// The AI master switch (spec §6.1).
  final bool isAiEnabled;
  final bool isOnboardingFinished;
  final AnalysisStart analysisStart;

  /// The language tag picked in Settings › Look › App language (such as `en`); null follows
  /// the phone's language.
  final String? appLanguage;

  // The key is older than AMOLED black: saved "light", "dark" and "system" still read.
  static const _themeKey = 'themeMode';
  static const _colorThemeKey = 'colorTheme';
  static const _aiKey = 'aiEnabled';
  /// Public for the backup: this key belongs to this phone and is never backed up.
  static const onboardingKey = 'onboardingFinished';
  static const _analysisKey = 'analysisStart';
  static const _appLanguageKey = 'appLanguage';

  /// Reads saved settings; a missing key or a value of the wrong type keeps the default.
  factory AppSettings.fromJson(Map<String, Object?> json) {
    const defaults = AppSettings();
    T? named<T extends Enum>(List<T> values, Object? name) =>
        values.where((value) => value.name == name).firstOrNull;
    final ai = json[_aiKey];
    final onboarding = json[onboardingKey];
    final appLanguage = json[_appLanguageKey];
    return AppSettings(
      theme: named(AppThemeChoice.values, json[_themeKey]) ?? defaults.theme,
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
      appLanguage: appLanguage is String ? appLanguage : defaults.appLanguage,
    );
  }

  Map<String, Object?> toJson() => {
    _themeKey: theme.name,
    _colorThemeKey: colorTheme.name,
    _aiKey: isAiEnabled,
    onboardingKey: isOnboardingFinished,
    _analysisKey: analysisStart.name,
    _appLanguageKey: appLanguage,
  };

  AppSettings copyWith({
    AppThemeChoice? theme,
    AppColorTheme? colorTheme,
    bool? isAiEnabled,
    bool? isOnboardingFinished,
    AnalysisStart? analysisStart,
    String? Function()? appLanguage,
  }) => AppSettings(
    theme: theme ?? this.theme,
    colorTheme: colorTheme ?? this.colorTheme,
    isAiEnabled: isAiEnabled ?? this.isAiEnabled,
    isOnboardingFinished: isOnboardingFinished ?? this.isOnboardingFinished,
    analysisStart: analysisStart ?? this.analysisStart,
    appLanguage: appLanguage == null ? this.appLanguage : appLanguage(),
  );

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.theme == theme &&
      other.colorTheme == colorTheme &&
      other.isAiEnabled == isAiEnabled &&
      other.isOnboardingFinished == isOnboardingFinished &&
      other.analysisStart == analysisStart &&
      other.appLanguage == appLanguage;

  @override
  int get hashCode => Object.hash(
    theme,
    colorTheme,
    isAiEnabled,
    isOnboardingFinished,
    analysisStart,
    appLanguage,
  );
}
