import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/app.dart';
import 'package:music_player/app/theme_settings.dart';
import 'package:music_player/core/widgets/mini_player.dart';

import '../core/ui_test_kit.dart';
import '../core/widgets/sample_widgets.dart';

Widget _miniPlayer() => MiniPlayer(
  state: miniPlayerSample,
  onOpen: () {},
  onPlayPause: () {},
  onSkipNext: () {},
  onSkipPrevious: () {},
);

Future<ProviderContainer> _pumpApp(
  WidgetTester tester, {
  ThemeMode themeMode = ThemeMode.light,
  double textScale = 1,
  bool withMiniPlayer = true,
}) async {
  usePhoneWindow(tester);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final container = ProviderContainer();
  addTearDown(container.dispose);
  container.read(themeSettingsProvider.notifier).setThemeMode(themeMode);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MusicPlayerApp(miniPlayer: withMiniPlayer ? _miniPlayer() : null),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

void main() {
  setUpAll(loadAppFonts);

  for (final variant in themeVariants) {
    testWidgets('shell lays out and meets tap-target guidelines · ${variant.name}', (tester) async {
      await _pumpApp(
        tester,
        themeMode: variant.brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
        textScale: variant.textScale,
      );
      expect(tester.takeException(), isNull);
      for (final tab in ['Library', 'Playlists', 'Search', 'Home']) {
        await tester.tap(find.text(tab).last);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      await expectAccessibleTapTargets(tester);
    });
  }

  testWidgets('tabs show their placeholder screens', (tester) async {
    await _pumpApp(tester);
    expect(find.text('The Home screen comes here.'), findsOneWidget);
    await tester.tap(find.text('Library'));
    await tester.pumpAndSettle();
    expect(find.text('The Library screen comes here.'), findsOneWidget);
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();
    expect(find.text('The Search screen comes here.'), findsOneWidget);
  });

  testWidgets('Settings is a pushed view: back button, no top-bar buttons, nav stays', (
    tester,
  ) async {
    await _pumpApp(tester);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('The Settings screen comes here.'), findsOneWidget);
    expect(find.byTooltip('Back'), findsOneWidget);
    expect(find.byTooltip('Settings'), findsNothing);
    expect(find.byTooltip('Your stats'), findsNothing);
    expect(find.text('Playlists'), findsOneWidget, reason: 'bottom navigation stays visible');

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('The Home screen comes here.'), findsOneWidget);
  });

  testWidgets('Stats hides only the Stats button', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.byTooltip('Your stats'));
    await tester.pumpAndSettle();
    expect(find.text('The Your stats screen comes here.'), findsOneWidget);
    expect(find.byTooltip('Your stats'), findsNothing);
    expect(find.byTooltip('Settings'), findsOneWidget);
  });

  testWidgets('tapping the current tab clears its pushed views', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('The Settings screen comes here.'), findsNothing);
    expect(find.text('The Home screen comes here.'), findsOneWidget);
  });

  testWidgets('Android back pops a pushed view before anything else', (tester) async {
    await _pumpApp(tester);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('The Settings screen comes here.'), findsNothing);
    expect(find.text('The Home screen comes here.'), findsOneWidget);
  });

  testWidgets('the mini player slot is empty when no mini player is given', (tester) async {
    await _pumpApp(tester, withMiniPlayer: false);
    expect(find.byType(MiniPlayer), findsNothing);
  });

  testWidgets('theme follows the system by default and the setting switches it', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(themeSettingsProvider).themeMode, ThemeMode.system);

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MusicPlayerApp()),
    );
    await tester.pumpAndSettle();
    BuildContext context() => tester.element(find.text('The Home screen comes here.'));
    expect(Theme.of(context()).brightness, Brightness.dark);

    container.read(themeSettingsProvider.notifier).setThemeMode(ThemeMode.light);
    await tester.pumpAndSettle();
    expect(Theme.of(context()).brightness, Brightness.light);
  });
}
