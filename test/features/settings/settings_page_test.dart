import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_color_theme.dart';
import 'package:music_player/features/settings/about_page.dart';
import 'package:music_player/features/settings/app_settings.dart';
import 'package:music_player/features/settings/settings_page.dart';
import 'package:music_player/features/settings/settings_ports.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';

import '../../core/ui_test_kit.dart';

void main() {
  late InMemorySettingsStore store;
  late int rescanCount;

  setUpAll(loadAppFonts);
  setUp(() {
    store = InMemorySettingsStore();
    rescanCount = 0;
  });

  Widget app(
    Widget page, {
    Brightness brightness = Brightness.light,
    double textScale = 1,
    SettingsScanStatus status = const SettingsScanStatus(
      activity: SettingsScanActivity.idle,
      songCount: 646,
    ),
  }) => ProviderScope(
    overrides: [
      sharedSettingsStoreProvider.overrideWithValue(store),
      settingsScanStatusProvider.overrideWithValue(status),
      settingsRescanProvider.overrideWithValue(() async => rescanCount++),
      settingsMusicFoldersPageProvider.overrideWithValue(
        (_) => const Text('Folders page stand-in'),
      ),
      appVersionProvider.overrideWithValue('1.0.0 (1)'),
    ],
    child: themedApp(page, brightness: brightness, textScale: textScale),
  );

  for (final variant in themeVariants) {
    testWidgets('Settings in ${variant.name}', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        app(
          const SettingsPage(),
          brightness: variant.brightness,
          textScale: variant.textScale,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Music folders'), findsOneWidget);
      expect(find.text('646 songs found'), findsOneWidget);
      await expectAccessibleTapTargets(tester);
      // The Look and About groups further down lay out at this size too.
      await tester.scrollUntilVisible(find.text('About and credits'), 300);
      await tester.pumpAndSettle();
      await expectAccessibleTapTargets(tester);
    });

    testWidgets('About in ${variant.name}', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        app(
          const AboutPage(),
          brightness: variant.brightness,
          textScale: variant.textScale,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Version 1.0.0 (1)'), findsOneWidget);
      await expectAccessibleTapTargets(tester);
    });
  }

  testWidgets(
    'turning AI off hides Import saved tags, saves, and offers Undo',
    (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(app(const SettingsPage()));
      await tester.pumpAndSettle();
      expect(find.text('Import saved tags'), findsOneWidget);

      await tester.tap(find.text('Song analysis and suggestions'));
      await tester.pumpAndSettle();

      expect(find.text('Import saved tags'), findsNothing);
      expect(
        find.text('AI features off. Tags and suggestions are hidden.'),
        findsOneWidget,
      );
      expect(AppSettings.fromJson(store.saved).isAiEnabled, isFalse);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(AppSettings.fromJson(store.saved).isAiEnabled, isTrue);
    },
  );

  testWidgets('Rescan runs the rescan; a running scan shows its progress', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app(const SettingsPage()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rescan library'));
    expect(rescanCount, 1);

    await tester.pumpWidget(
      app(
        const SettingsPage(),
        status: const SettingsScanStatus(
          activity: SettingsScanActivity.running,
          songCount: 646,
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Checking your music…'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });

  testWidgets('picking a colour theme and a theme saves them', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app(const SettingsPage()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Candy'), 300);
    // The Playback group pushed Look down: scrollUntilVisible can stop with Candy at the edge.
    await tester.ensureVisible(find.text('Candy'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Candy'));
    await tester.pumpAndSettle();
    expect(find.text('Candy colours on'), findsOneWidget);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    final saved = AppSettings.fromJson(store.saved);
    expect(saved.colorTheme, AppColorTheme.candy);
    expect(saved.themeMode, ThemeMode.dark);
  });
}
