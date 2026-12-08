import 'package:flutter/material.dart';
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
    this.doColoursFollowSong = true,
    this.isAiEnabled = true,
    this.isOnboardingFinished = false,
    this.analysisStart = AnalysisStart.onlyWhileCharging,
    this.appLanguage,
  });

  final AppThemeChoice theme;

  /// The app takes colours from the cover of the song playing.
  final bool doColoursFollowSong;

  /// The AI master switch (spec §6.1).
  final bool isAiEnabled;
  final bool isOnboardingFinished;
  final AnalysisStart analysisStart;

  /// The language tag picked in Settings › Look › App language (such as `en`); null follows
  /// the phone's language.
  final String? appLanguage;

  static const _themeKey = 'themeMode';
  static const _coloursFollowSongKey = 'coloursFollowSong';

  /// Versions before [_coloursFollowSongKey] saved a colour theme here, next to a [_themeKey] of
  /// light, dark, amoledBlack or system. Old settings files and backups still have it.
  static const _oldColourThemeKey = 'colorTheme';
  static const _aiKey = 'aiEnabled';
  /// Public for the backup: this key belongs to this phone and is never backed up.
  static const onboardingKey = 'onboardingFinished';
  static const _analysisKey = 'analysisStart';
  static const _appLanguageKey = 'appLanguage';

  /// Reads saved settings; a missing key or a value of the wrong type keeps the default.
  factory AppSettings.fromJson(Map<String, Object?> json) {
    const defaults = AppSettings();
    final look = _lookFromJson(json);
    final ai = json[_aiKey];
    final onboarding = json[onboardingKey];
    final appLanguage = json[_appLanguageKey];
    return AppSettings(
      theme: look.theme,
      doColoursFollowSong: look.doColoursFollowSong,
      isAiEnabled: ai is bool ? ai : defaults.isAiEnabled,
      isOnboardingFinished: onboarding is bool
          ? onboarding
          : defaults.isOnboardingFinished,
      analysisStart:
          _named(AnalysisStart.values, json[_analysisKey]) ??
          defaults.analysisStart,
      appLanguage: appLanguage is String ? appLanguage : defaults.appLanguage,
    );
  }

  static T? _named<T extends Enum>(List<T> values, Object? name) =>
      values.where((value) => value.name == name).firstOrNull;

  static ({AppThemeChoice theme, bool doColoursFollowSong}) _lookFromJson(
    Map<String, Object?> json,
  ) {
    const defaults = AppSettings();
    final theme = _named(AppThemeChoice.values, json[_themeKey]) ?? defaults.theme;
    final follows = json[_coloursFollowSongKey];
    if (follows is bool) return (theme: theme, doColoursFollowSong: follows);
    final oldPastel = switch (json[_oldColourThemeKey]) {
      'candy' => AppThemeChoice.candy,
      'sky' => AppThemeChoice.sky,
      'cloud' => AppThemeChoice.cloud,
      _ => null,
    };
    if (oldPastel == null) {
      return (theme: theme, doColoursFollowSong: defaults.doColoursFollowSong);
    }
    // The pastel themes have no dark look: a dark screen must not turn bright.
    final isDark = theme.themeMode == ThemeMode.dark;
    return (theme: isDark ? theme : oldPastel, doColoursFollowSong: false);
  }

  /// A null value removes its key from the saved settings.
  Map<String, Object?> toJson() => {
    _themeKey: theme.name,
    _coloursFollowSongKey: doColoursFollowSong,
    _oldColourThemeKey: null,
    _aiKey: isAiEnabled,
    onboardingKey: isOnboardingFinished,
    _analysisKey: analysisStart.name,
    _appLanguageKey: appLanguage,
  };

  AppSettings copyWith({
    AppThemeChoice? theme,
    bool? doColoursFollowSong,
    bool? isAiEnabled,
    bool? isOnboardingFinished,
    AnalysisStart? analysisStart,
    String? Function()? appLanguage,
  }) => AppSettings(
    theme: theme ?? this.theme,
    doColoursFollowSong: doColoursFollowSong ?? this.doColoursFollowSong,
    isAiEnabled: isAiEnabled ?? this.isAiEnabled,
    isOnboardingFinished: isOnboardingFinished ?? this.isOnboardingFinished,
    analysisStart: analysisStart ?? this.analysisStart,
    appLanguage: appLanguage == null ? this.appLanguage : appLanguage(),
  );

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.theme == theme &&
      other.doColoursFollowSong == doColoursFollowSong &&
      other.isAiEnabled == isAiEnabled &&
      other.isOnboardingFinished == isOnboardingFinished &&
      other.analysisStart == analysisStart &&
      other.appLanguage == appLanguage;

  @override
  int get hashCode => Object.hash(
    theme,
    doColoursFollowSong,
    isAiEnabled,
    isOnboardingFinished,
    analysisStart,
    appLanguage,
  );
}
