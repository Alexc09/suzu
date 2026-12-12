import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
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
      doColoursFollowSong: false,
      isAiEnabled: false,
      isOnboardingFinished: true,
      analysisStart: AnalysisStart.notNow,
    );
    expect(AppSettings.fromJson(settings.toJson()), settings);
  });

  test('every theme is saved and read back by its name, Fox too', () {
    for (final theme in AppThemeChoice.values) {
      final saved = const AppSettings().copyWith(theme: theme).toJson();
      expect(AppSettings.fromJson(saved).theme, theme);
    }
    expect(const AppSettings().copyWith(theme: AppThemeChoice.fox).toJson()['themeMode'], 'fox');
  });

  group('a theme and colour theme saved by an older version', () {
    const system = AppThemeChoice.system;
    const light = AppThemeChoice.light;
    const dark = AppThemeChoice.dark;
    const black = AppThemeChoice.amoledBlack;
    const candy = AppThemeChoice.candy;
    const sky = AppThemeChoice.sky;
    const cloud = AppThemeChoice.cloud;
    // (old theme, old colour theme): (theme, colours follow the song)
    const expected = {
      ('system', 'tonal'): (system, true),
      ('light', 'tonal'): (light, true),
      ('dark', 'tonal'): (dark, true),
      ('amoledBlack', 'tonal'): (black, true),
      ('system', 'candy'): (candy, true),
      ('light', 'candy'): (candy, true),
      ('dark', 'candy'): (candy, true),
      ('amoledBlack', 'candy'): (candy, true),
      ('system', 'sky'): (sky, true),
      ('light', 'sky'): (sky, true),
      ('dark', 'sky'): (sky, true),
      ('amoledBlack', 'sky'): (sky, true),
      ('system', 'cloud'): (cloud, true),
      ('light', 'cloud'): (cloud, true),
      ('dark', 'cloud'): (cloud, true),
      ('amoledBlack', 'cloud'): (cloud, true),
      // Saved before there were colour themes, or with only a colour theme picked.
      ('dark', null): (dark, true),
      (null, 'candy'): (candy, true),
    };
    for (final MapEntry(key: (theme, colourTheme), value: look) in expected.entries) {
      test('$theme with $colourTheme', () async {
        final store = InMemorySettingsStore({'themeMode': ?theme, 'colorTheme': ?colourTheme});
        final loaded = await loadAppSettings(store);
        expect((loaded.theme, loaded.doColoursFollowSong), look);

        // The next change saves it in the new form, and it stays the same.
        final container = ProviderContainer(
          overrides: [
            sharedSettingsStoreProvider.overrideWithValue(store),
            initialAppSettingsProvider.overrideWithValue(loaded),
          ],
        );
        addTearDown(container.dispose);
        await container.read(appSettingsProvider.notifier).setAiEnabled(false);
        expect(store.saved, isNot(contains('colorTheme')));
        final saved = AppSettings.fromJson(store.saved);
        expect((saved.theme, saved.doColoursFollowSong), look);
      });
    }
  });

  test('a new install starts on Light; a saved theme, Follow system too, stays', () async {
    expect((await loadAppSettings(InMemorySettingsStore())).theme, AppThemeChoice.light);
    expect(
      (await loadAppSettings(InMemorySettingsStore({'aiEnabled': false}))).theme,
      AppThemeChoice.light,
    );
    for (final theme in AppThemeChoice.values) {
      final loaded = await loadAppSettings(InMemorySettingsStore({'themeMode': theme.name}));
      expect(loaded.theme, theme);
    }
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
      'coloursFollowSong': 'no',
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
        initialAppSettingsProvider.overrideWithValue(await loadAppSettings(store)),
      ],
    );
    addTearDown(container.dispose);
    final settings = container.read(appSettingsProvider.notifier);

    settings.setTheme(AppThemeChoice.dark);
    await settings.setAiEnabled(false);

    expect(store.writeCount, 2);
    expect(AppSettings.fromJson(store.saved).theme, AppThemeChoice.dark);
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
    await container.read(homeRowsStoreProvider).setCollapsed('more-like', isCollapsed: true);

    await container.read(appSettingsProvider.notifier).setTheme(AppThemeChoice.dark);

    expect(store.saved[HomeRowsStore.collapsedRowsKey], ['more-like']);
    expect(AppSettings.fromJson(store.saved).theme, AppThemeChoice.dark);
  });

  group('JSON file store', () {
    late Directory folder;
    setUp(() async => folder = await Directory.systemTemp.createTemp('settings_test'));
    tearDown(() => folder.delete(recursive: true));

    test('writes and reads back', () async {
      final store = JsonFileSettingsStore(folder: () async => folder);
      expect(await store.read(), isEmpty);
      await store.write({'aiEnabled': false});
      expect(await store.read(), {'aiEnabled': false});
    });

    test('a damaged file reads as no settings instead of failing', () async {
      await File('${folder.path}/${JsonFileSettingsStore.fileName}').writeAsString('{not json');
      expect(await JsonFileSettingsStore(folder: () async => folder).read(), isEmpty);
    });
  });
}
