import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/theme/app_color_theme.dart';

import 'app_settings.dart';
import 'settings_store.dart';

/// Where settings are saved. lib/app overrides it with [JsonFileSettingsStore]; tests with an
/// [InMemorySettingsStore].
final settingsStoreProvider = Provider<SettingsStore>(
  (ref) => throw UnimplementedError(
    'Override settingsStoreProvider in lib/app with a JsonFileSettingsStore',
  ),
);

/// The settings read once at start (by [loadAppSettings]). lib/app overrides it with the loaded
/// value; until then the defaults apply.
final initialAppSettingsProvider = Provider<AppSettings>(
  (ref) => const AppSettings(),
);

/// Reads the saved settings once, before the app starts.
Future<AppSettings> loadAppSettings(SettingsStore store) async =>
    AppSettings.fromJson(await store.read());

/// The app's settings. Every change is saved at once.
final appSettingsProvider = NotifierProvider<AppSettingsViewModel, AppSettings>(
  AppSettingsViewModel.new,
);

class AppSettingsViewModel extends Notifier<AppSettings> {
  /// Writes run one after another, so two quick changes never write the file at the same time.
  Future<void> _lastWrite = Future.value();

  @override
  AppSettings build() => ref.watch(initialAppSettingsProvider);

  Future<void> setThemeMode(ThemeMode mode) =>
      _update(state.copyWith(themeMode: mode));

  Future<void> setColorTheme(AppColorTheme colorTheme) =>
      _update(state.copyWith(colorTheme: colorTheme));

  Future<void> setAiEnabled(bool isEnabled) =>
      _update(state.copyWith(isAiEnabled: isEnabled));

  /// Onboarding is done: it never shows again.
  Future<void> finishOnboarding(AnalysisStart analysisStart) => _update(
    state.copyWith(isOnboardingFinished: true, analysisStart: analysisStart),
  );

  Future<void> _update(AppSettings next) {
    if (next == state) return Future.value();
    state = next;
    final store = ref.read(settingsStoreProvider);
    return _lastWrite = _lastWrite.then((_) => store.write(next.toJson()));
  }
}
