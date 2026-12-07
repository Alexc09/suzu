import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_color_theme.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/features/settings/app_settings.dart';
import 'package:music_player/features/settings/app_settings_view_model.dart';
import 'package:music_player/data/settings/home_rows_store.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';

void main() {
  test('settings survive a round trip through JSON', () {
    const settings = AppSettings(
      theme: AppThemeChoice.amoledBlack,
      appLanguage: 'en',
      colorTheme: AppColorTheme.candy,
      isAiEnabled: false,
      isOnboardingFinished: true,
      analysisStart: AnalysisStart.notNow,
    );
    expect(AppSettings.fromJson(settings.toJson()), settings);
  });

  test('a theme saved before AMOLED black still reads', () {
    expect(
      AppSettings.fromJson({'themeMode': 'dark'}).theme,
      AppThemeChoice.dark,
    );
    expect(
      AppSettings.fromJson({'themeMode': 'system'}).theme,
      AppThemeChoice.system,
    );
  });

  test('following the phone language removes the saved key', () async {
    final store = InMemorySettingsStore();
    final container = ProviderContainer(
      overrides: [sharedSettingsStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    final settings = container.read(appSettingsProvider.notifier);
    await settings.setAppLanguage('en');
    expect(store.saved['appLanguage'], 'en');
    await settings.setAppLanguage(null);
    expect(store.saved.containsKey('appLanguage'), isFalse);
    expect(container.read(appSettingsProvider).appLanguage, isNull);
  });

  test('missing keys and values of the wrong type keep the defaults', () {
    final settings = AppSettings.fromJson({
      'themeMode': 'purple',
      'colorTheme': 3,
      'aiEnabled': 'yes',
      'appLanguage': 7,
    });
    expect(settings, const AppSettings());
  });

  test('a saved wallpaper colour source and Now playing style are ignored', () {
    final settings = AppSettings.fromJson({
      'colorTheme': 'tonal',
      'colourSource': 'materialYou',
      'nowPlaying.style': 'lyricsFirst',
    });
    expect(settings, const AppSettings());
  });

  test('every change is saved, in order', () async {
    final store = InMemorySettingsStore();
    final container = ProviderContainer(
      overrides: [
        sharedSettingsStoreProvider.overrideWithValue(store),
        initialAppSettingsProvider.overrideWithValue(
          await loadAppSettings(store),
        ),
      ],
    );
    addTearDown(container.dispose);
    final settings = container.read(appSettingsProvider.notifier);

    settings.setTheme(AppThemeChoice.light);
    await settings.setAiEnabled(false);

    expect(store.writeCount, 2);
    expect(AppSettings.fromJson(store.saved).theme, AppThemeChoice.light);
    expect(AppSettings.fromJson(store.saved).isAiEnabled, isFalse);

    await settings.finishOnboarding(AnalysisStart.now);
    expect(AppSettings.fromJson(store.saved).isOnboardingFinished, isTrue);
  });

  test('a settings change keeps the Home rows key in the same file', () async {
    final store = InMemorySettingsStore();
    final container = ProviderContainer(
      overrides: [sharedSettingsStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    await container
        .read(homeRowsStoreProvider)
        .setCollapsed('more-like', isCollapsed: true);

    await container
        .read(appSettingsProvider.notifier)
        .setTheme(AppThemeChoice.dark);

    expect(store.saved[HomeRowsStore.collapsedRowsKey], ['more-like']);
    expect(AppSettings.fromJson(store.saved).theme, AppThemeChoice.dark);
  });

  group('JSON file store', () {
    late Directory folder;
    setUp(
      () async =>
          folder = await Directory.systemTemp.createTemp('settings_test'),
    );
    tearDown(() => folder.delete(recursive: true));

    test('writes and reads back', () async {
      final store = JsonFileSettingsStore(folder: () async => folder);
      expect(await store.read(), isEmpty);
      await store.write({'aiEnabled': false});
      expect(await store.read(), {'aiEnabled': false});
    });

    test('a damaged file reads as no settings instead of failing', () async {
      await File(
        '${folder.path}/${JsonFileSettingsStore.fileName}',
      ).writeAsString('{not json');
      expect(
        await JsonFileSettingsStore(folder: () async => folder).read(),
        isEmpty,
      );
    });
  });
}
