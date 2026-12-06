import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_color_theme.dart';
import '../../core/theme/app_theme_choice.dart';
import '../../data/settings/settings_providers.dart';
import '../../data/settings/settings_store.dart';
import 'app_settings.dart';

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
  @override
  AppSettings build() => ref.watch(initialAppSettingsProvider);

  Future<void> setTheme(AppThemeChoice theme) =>
      _update(state.copyWith(theme: theme));

  /// [languageTag] null follows the phone's language.
  Future<void> setAppLanguage(String? languageTag) =>
      _update(state.copyWith(appLanguage: () => languageTag));

  Future<void> setColorTheme(AppColorTheme colorTheme) =>
      _update(state.copyWith(colorTheme: colorTheme));

  Future<void> setColourSource(ColourSource colourSource) =>
      _update(state.copyWith(colourSource: colourSource));

  Future<void> setAiEnabled(bool isEnabled) =>
      _update(state.copyWith(isAiEnabled: isEnabled));

  Future<void> setAnalysisStart(AnalysisStart analysisStart) =>
      _update(state.copyWith(analysisStart: analysisStart));

  /// Onboarding is done: it never shows again.
  Future<void> finishOnboarding(AnalysisStart analysisStart) => _update(
    state.copyWith(isOnboardingFinished: true, analysisStart: analysisStart),
  );

  /// Reads the saved settings again, after a restore wrote them (nothing is written).
  Future<void> reloadSaved() async {
    final saved = await ref.read(keyValueSettingsProvider).readAll();
    if (ref.mounted) state = AppSettings.fromJson(saved);
  }

  Future<void> _update(AppSettings next) {
    if (next == state) return Future.value();
    state = next;
    // Only this screen's keys: the settings file also holds the data stores' keys (Home rows,
    // Library sort, recent searches), and [KeyValueSettings] keeps them and orders the writes.
    return ref.read(keyValueSettingsProvider).writeAll(next.toJson());
  }
}
