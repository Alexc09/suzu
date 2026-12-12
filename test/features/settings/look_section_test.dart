import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/core/widgets/option_rows.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/settings/app_settings.dart';
import 'package:music_player/features/settings/app_settings_view_model.dart';
import 'package:music_player/features/settings/look_section.dart';
import 'package:music_player/features/settings/theme_sheet.dart';

import '../../core/ui_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  for (final variant in themeVariants) {
    testWidgets('Look: Theme, the switch and App language, icons in line, ${variant.name}', (
      tester,
    ) async {
      usePhoneWindow(tester, size: const Size(360, 800));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedSettingsStoreProvider.overrideWithValue(InMemorySettingsStore())],
          child: themedApp(
            const SingleChildScrollView(child: LookSection()),
            brightness: variant.brightness,
            textScale: variant.textScale,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.widgetList<OptionRow>(find.byType(OptionRow)).map((row) => row.title), [
        'Theme',
        'Colours follow the song',
        'App language',
      ]);
      final tiles = find.byType(OptionIconTile);
      expect({for (var i = 0; i < 3; i++) tester.getRect(tiles.at(i)).left}, hasLength(1));
      expect(tester.takeException(), isNull);
      await expectAccessibleTapTargets(tester);
    });

    testWidgets('the Theme list on a narrow phone, ${variant.name}', (tester) async {
      usePhoneWindow(tester, size: const Size(360, 800));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedSettingsStoreProvider.overrideWithValue(InMemorySettingsStore())],
          child: themedApp(
            const ThemeSheet(),
            brightness: variant.brightness,
            textScale: variant.textScale,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final lefts = {
        for (final name in ['Light', 'Dark', 'AMOLED black', 'Candy', 'Sky', 'Cloud', 'Fox'])
          tester.getCenter(find.text(name)).dx.round(),
      };
      expect(lefts, hasLength(variant.textScale >= 2 ? 1 : 3));
      // Fox is alone on the last row, under Candy.
      expect(tester.getCenter(find.text('Fox')).dx, tester.getCenter(find.text('Candy')).dx);
      expect(
        tester.getTopLeft(find.text('Fox')).dy,
        greaterThan(tester.getBottomLeft(find.text('Cloud')).dy),
      );
      expect(tester.takeException(), isNull);
      await expectAccessibleTapTargets(tester);
    });
  }

  // Fox is always light, so it has a light and a 200% text picture, no dark one.
  for (final variant in themeVariants.where((variant) => variant.brightness == Brightness.light)) {
    final suffix = variant.name.replaceAll(RegExp('[ %]+'), '_');

    testWidgets('Fox: the Theme list with Fox picked, ${variant.name}', (tester) async {
      usePhoneWindow(tester, size: const Size(412, 1100));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedSettingsStoreProvider.overrideWithValue(InMemorySettingsStore()),
            initialAppSettingsProvider.overrideWithValue(
              const AppSettings(theme: AppThemeChoice.fox),
            ),
          ],
          child: themedApp(
            const ThemeSheet(),
            theme: AppThemeChoice.fox,
            textScale: variant.textScale,
            disableAnimations: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final foxName = tester.widget<Text>(find.text('Fox'));
      expect(foxName.style!.fontWeight, FontWeight.w700, reason: 'Fox is the picked theme');
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byType(ThemeSheet),
        matchesGoldenFile('goldens/theme_sheet_fox_$suffix.png'),
      );
    });

    testWidgets('Fox: Settings › Look, ${variant.name}', (tester) async {
      usePhoneWindow(tester, size: const Size(412, 500));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedSettingsStoreProvider.overrideWithValue(InMemorySettingsStore()),
            initialAppSettingsProvider.overrideWithValue(
              const AppSettings(theme: AppThemeChoice.fox),
            ),
          ],
          child: themedApp(
            const SingleChildScrollView(child: LookSection()),
            theme: AppThemeChoice.fox,
            textScale: variant.textScale,
            disableAnimations: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Fox'), findsOneWidget); // the Theme row's subtitle
      expect(
        find.text('Buttons and Now playing take their colours from the cover of the song playing.'),
        findsOneWidget,
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/look_section_fox_$suffix.png'),
      );
    });
  }

  testWidgets('the small line of the switch says what it does in this theme', (tester) async {
    usePhoneWindow(tester);
    final container = ProviderContainer(
      overrides: [sharedSettingsStoreProvider.overrideWithValue(InMemorySettingsStore())],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: themedApp(const SingleChildScrollView(child: LookSection())),
      ),
    );
    final settings = container.read(appSettingsProvider.notifier);
    const end = 'take their colours from the cover of the song playing.';
    for (final theme in AppThemeChoice.values) {
      await settings.setTheme(theme);
      await tester.pumpAndSettle();
      final isPastel = theme.index >= AppThemeChoice.candy.index;
      final start = isPastel ? 'Buttons and Now playing' : 'The background and buttons';
      expect(find.text('$start $end'), findsOneWidget, reason: theme.name);
    }
    await settings.setColoursFollowSong(false);
    await tester.pumpAndSettle();
    expect(find.text('Off. The colours stay the same for every song.'), findsOneWidget);
  });
}
