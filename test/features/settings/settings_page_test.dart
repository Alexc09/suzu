import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/data/chords/chords_settings.dart';
import 'package:music_player/features/settings/about_page.dart';
import 'package:music_player/features/settings/app_settings.dart';
import 'package:music_player/features/settings/app_settings_view_model.dart';
import 'package:music_player/features/settings/credits.dart';
import 'package:music_player/features/settings/settings_page.dart';
import 'package:music_player/features/settings/settings_ports.dart';
import 'package:music_player/features/settings/theme_sheet.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/platform/fake_car_service.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_song_trash_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';

void main() {
  late InMemorySettingsStore store;
  late int rescanCount;
  late FakeLibraryService library;

  setUpAll(loadAppFonts);
  setUp(() {
    store = InMemorySettingsStore();
    rescanCount = 0;
    library = FakeLibraryService();
  });

  Widget app(
    Widget page, {
    Brightness brightness = Brightness.light,
    double textScale = 1,
    SettingsScanStatus status = const SettingsScanStatus(
      activity: SettingsScanActivity.idle,
      songCount: 646,
    ),
    bool hasSoundPage = false,
  }) => ProviderScope(
    overrides: [
      sharedSettingsStoreProvider.overrideWithValue(store),
      carServiceProvider.overrideWithValue(FakeCarService()),
      libraryServiceProvider.overrideWithValue(library),
      songTrashServiceProvider.overrideWithValue(FakeSongTrashService()),
      settingsScanStatusProvider.overrideWithValue(status),
      settingsRescanProvider.overrideWithValue((_) async => rescanCount++),
      settingsMusicFoldersPageProvider.overrideWithValue(
        (_) => const Text('Folders page stand-in'),
      ),
      if (hasSoundPage)
        settingsSoundPageProvider.overrideWithValue(
          ({required showLevelling}) => Text('Sound page stand-in, levelling $showLevelling'),
        ),
      if (hasSoundPage)
        settingsOpenEffectsProvider.overrideWithValue(
          (context) => Navigator.of(
            context,
          ).push(MaterialPageRoute<void>(builder: (_) => const Text('EQ & FX stand-in'))),
        ),
      appVersionProvider.overrideWithValue('1.1.0'),
      libraryCreditsProvider.overrideWith(
        (ref) => Credits.parse(File(Credits.assetPath).readAsStringSync()).libraries,
      ),
    ],
    child: themedApp(page, brightness: brightness, textScale: textScale),
  );

  for (final variant in themeVariants) {
    testWidgets('Settings in ${variant.name}', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        app(const SettingsPage(), brightness: variant.brightness, textScale: variant.textScale),
      );
      await tester.pumpAndSettle();
      expect(find.text('Music folders'), findsOneWidget);
      expect(find.text('646 songs found'), findsOneWidget);
      expect(find.text('Delete without asking'), findsOneWidget);
      await expectAccessibleTapTargets(tester);
      // The Look and About groups further down lay out at this size too.
      await tester.scrollUntilVisible(find.text('About and credits'), 300);
      await tester.pumpAndSettle();
      await expectAccessibleTapTargets(tester);
    });

    testWidgets('About in ${variant.name}', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        app(const AboutPage(), brightness: variant.brightness, textScale: variant.textScale),
      );
      await tester.pumpAndSettle();
      expect(find.text('Version 1.1.0'), findsOneWidget);
      await expectAccessibleTapTargets(tester);
      await tester.scrollUntilVisible(find.text('ONNX Runtime'), 300);
      expect(find.text('MIT License'), findsWidgets);
      await expectAccessibleTapTargets(tester);
    });
  }

  for (final variant in themeVariants) {
    testWidgets('Settings › Chords in ${variant.name}', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        app(
          Consumer(
            builder: (context, ref, _) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const SettingsPage(startsAtChords: true)),
              ),
              // As in the app, the setting is read before Settings opens.
              child: Text('Open, chord detail: ${ref.watch(chordsSettingsProvider).model.name}'),
            ),
          ),
          brightness: variant.brightness,
          textScale: variant.textScale,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open, chord detail: fast'));
      await tester.pumpAndSettle();
      final heading = tester.getTopLeft(find.text('Chords')).dy;
      expect(heading, inInclusiveRange(40, 200), reason: 'just below the top bar');
      final words = find.text('Detailed').hitTestable();
      final place = tester.getTopLeft(words);
      await tester.tap(words);
      await tester.pumpAndSettle();
      expect((await store.read())['chords.model'], 'detailed');
      expect(tester.getTopLeft(words), place, reason: 'the row keeps its height');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the screen reader hears only the chosen kind of chord detail', (tester) async {
    final semantics = tester.ensureSemantics();
    usePhoneWindow(tester);
    await tester.pumpWidget(app(const SettingsPage(startsAtChords: true)));
    await tester.pumpAndSettle();
    final l10n = AppLocalizations.of(tester.element(find.text('Chord detail')));
    final row = tester.getSemantics(find.text('Chord detail')).label;
    expect(row, contains(l10n.chordsModelFastText));
    expect(row, isNot(contains(l10n.chordsModelDetailedText)));
    expect(l10n.chordsModelFastText.allMatches(row), hasLength(1));
    semantics.dispose();
  });

  testWidgets('the licence list uses the app\'s British spelling', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app(const AboutPage()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('All open-source licences'), 300);
    await tester.ensureVisible(find.text('All open-source licences'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All open-source licences'));
    await tester.pumpAndSettle();
    expect(find.text('Licences'), findsWidgets);
    expect(find.text('Licenses'), findsNothing);
  });

  testWidgets('turning AI off hides Re-analyse library, saves, and offers Undo', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app(const SettingsPage()));
    await tester.pumpAndSettle();
    expect(find.text('Re-analyse library'), findsOneWidget);

    await tester.tap(find.text('Song analysis and suggestions'));
    await pumpMessage(tester);

    expect(find.text('Re-analyse library'), findsNothing);
    expect(
      find.text('AI features off. Tags, suggestions and sound mixes are hidden.'),
      findsOneWidget,
    );
    expect(AppSettings.fromJson(store.saved).isAiEnabled, isFalse);
    expect(library.notificationRequestCount, 0);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(AppSettings.fromJson(store.saved).isAiEnabled, isTrue);
    // AI back on restarts song analysis: notifications are asked for, as in setup.
    expect(library.notificationRequestCount, 1);
  });

  testWidgets('Rescan runs the rescan; a running scan shows its progress', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app(const SettingsPage()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rescan library'));
    expect(rescanCount, 1);

    await tester.pumpWidget(
      app(
        const SettingsPage(),
        status: const SettingsScanStatus(activity: SettingsScanActivity.running, songCount: 646),
      ),
    );
    await tester.pump();
    expect(find.text('Checking your music…'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });

  testWidgets('a rescan with no changes says the time it checked, not "just now"', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      app(
        const SettingsPage(),
        status: SettingsScanStatus(
          activity: SettingsScanActivity.finishedNoChanges,
          songCount: 121,
          checkedAt: DateTime(2026, 12, 6, 14, 29),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No changes. 121 songs. Checked at 2:29 PM.'), findsOneWidget);
  });

  testWidgets('Look has one Theme and the song colours switch; both are saved', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app(const SettingsPage()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Colours follow the song'), 300);
    await Scrollable.ensureVisible(
      tester.element(find.text('Colours follow the song')),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    expect(find.text('Colour theme'), findsNothing);
    await tester.tap(find.text('Colours follow the song'));
    await tester.pumpAndSettle();
    expect(AppSettings.fromJson(store.saved).doColoursFollowSong, isFalse);

    await tester.tap(find.text('Theme'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Candy'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Candy'));
    await tester.pumpAndSettle();
    expect(AppSettings.fromJson(store.saved).theme, AppThemeChoice.candy);
    // The list stays open, for the next one.
    await tester.tap(find.text('Sky'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.byType(ThemeSheet), findsNothing);
    final saved = AppSettings.fromJson(store.saved);
    expect((saved.theme, saved.doColoursFollowSong), (AppThemeChoice.sky, false));
    expect(find.text('Sky'), findsOneWidget); // the row's subtitle
  });

  testWidgets('the Theme row says what Follow system is now', (tester) async {
    usePhoneWindow(tester);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(app(const SettingsPage()));
    // A new install starts on Light: pick Follow system, the theme this test is about.
    ProviderScope.containerOf(
      tester.element(find.byType(SettingsPage)),
    ).read(appSettingsProvider.notifier).setTheme(AppThemeChoice.system);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Theme'), 300);
    // The Backup group above Look leaves Theme at the bottom edge: bring it fully on screen.
    await Scrollable.ensureVisible(tester.element(find.text('Theme')), alignment: 0.5);
    await tester.pumpAndSettle();
    expect(find.text('Follow system · now dark'), findsOneWidget);
    await tester.tap(find.text('Theme'));
    await tester.pumpAndSettle();
    const names = [
      'Follow system',
      'Light',
      'Dark',
      'AMOLED black',
      'Candy',
      'Sky',
      'Cloud',
      'Fox',
    ];
    final tops = [for (final name in names) tester.getTopLeft(find.text(name)).dy];
    expect(tops, [...tops]..sort(), reason: 'the order of the list');
    expect(find.text('Light or dark, the same as your phone. Now: dark.'), findsOneWidget);
    await expectAccessibleTapTargets(tester);
  });

  testWidgets('App language lists the app languages; picking one saves it', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app(const SettingsPage()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('App language'), 300);
    expect(find.text('Phone’s language (English)'), findsOneWidget);
    await tester.ensureVisible(find.text('App language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('App language'));
    await tester.pumpAndSettle();

    expect(find.text('Phone’s language'), findsOneWidget);
    expect(find.text('English, from your phone’s settings'), findsOneWidget);
    expect(find.text('English'), findsNWidgets(2)); // own name and shown name
    await expectAccessibleTapTargets(tester);

    await tester.tap(find.text('English').first);
    await tester.pumpAndSettle();
    expect(AppSettings.fromJson(store.saved).appLanguage, 'en');

    expect(find.byType(TextField), findsOneWidget);

    await tester.tap(find.text('Phone’s language'));
    await tester.pumpAndSettle();
    expect(AppSettings.fromJson(store.saved).appLanguage, isNull);
  });

  testWidgets('EQ & FX opens its sheet, Loudness levelling the equalizer page there', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app(const SettingsPage(), hasSoundPage: true));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Equalizer, effects and headphones'), 300);
    // Moves the group clear of the top bar.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 250));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Equalizer, effects and headphones'));
    await tester.pumpAndSettle();
    expect(find.text('EQ & FX stand-in'), findsOneWidget);

    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Makes quiet and loud songs play at a similar volume'));
    await tester.pumpAndSettle();
    expect(find.text('Sound page stand-in, levelling true'), findsOneWidget);
  });
}
