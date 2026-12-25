import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/lyrics/lyrics_settings.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/settings/about_page.dart';
import 'package:music_player/features/settings/battery_helper/battery_helper_page.dart';
import 'package:music_player/features/settings/battery_helper/battery_still_stops.dart';
import 'package:music_player/features/settings/credits.dart';
import 'package:music_player/features/settings/lyrics_section.dart';
import 'package:music_player/platform/bridge/bridge.g.dart' as bridge;
import 'package:music_player/platform/fake_song_lyrics_service.dart';

import '../../core/ui_test_kit.dart';
import 'layout_test_kit.dart';

const String _batteryChannel =
    'dev.flutter.pigeon.music_player.BatteryHostApi.getBatteryHelperInfo';

/// The battery helper's other cards and phone brands, the libraries of About and the Lyrics
/// settings hold their words in every language, at normal and at large text.
void main() {
  setUpAll(loadAppFonts);

  Future<void> openPage(WidgetTester tester, Widget page) async {
    await pumpLayoutApp(tester);
    await openLayout(tester, (context) {
      unawaited(
        Navigator.of(
          context,
          rootNavigator: true,
        ).push(MaterialPageRoute<void>(builder: (_) => page)),
      );
    });
  }

  for (final (use, manufacturer) in [
    (bridge.BatteryUse.optimised, 'xiaomi'),
    (bridge.BatteryUse.unrestricted, 'google'),
    (bridge.BatteryUse.unknown, 'Made-up maker'),
  ]) {
    testWidgets('Battery helper: ${use.name}, $manufacturer', (tester) async {
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMessageHandler(
        _batteryChannel,
        (_) async => bridge.BatteryHostApi.pigeonChannelCodec.encodeMessage([
          bridge.BatteryHelperInfo(batteryUse: use, manufacturer: manufacturer),
        ]),
      );
      addTearDown(() => messenger.setMockMessageHandler(_batteryChannel, null));
      await openPage(tester, const BatteryHelperPage());
      final stillStops = find.byType(BatteryStillStopsRow);
      if (use == bridge.BatteryUse.unrestricted) {
        await tapLayout(tester, stillStops);
      } else {
        expect(stillStops, findsNothing);
      }
      await expectLayoutHolds(tester, 'Battery ${use.name}');
    });
  }

  testWidgets('About with its libraries', (tester) async {
    await openPage(tester, const AboutPage());
    final container = containerOf(tester);
    expect(container.read(libraryCreditsProvider).value, isNotEmpty);
    await expectLayoutHolds(tester, 'Libraries');
  });

  testWidgets('Lyrics settings where lyrics files need a folder', (tester) async {
    final container = ProviderContainer(
      overrides: [
        sharedSettingsStoreProvider.overrideWithValue(InMemorySettingsStore()),
        settingsLyricsFilesProvider.overrideWithValue(FakeSongLyricsService(canReadFiles: false)),
      ],
    );
    addTearDown(container.dispose);
    await openPage(
      tester,
      UncontrolledProviderScope(
        container: container,
        child: const Scaffold(
          body: SafeArea(child: SingleChildScrollView(child: LyricsSection())),
        ),
      ),
    );
    expect(find.text('Read lyrics files'), findsOneWidget);
    final faults = await layoutFaultsOf(tester, 'Lyrics online off');
    await tester.runAsync(
      () => container.read(lyricsSettingsProvider.notifier).setOnlineLookup(true),
    );
    await settleLayout(tester);
    faults.addAll(await layoutFaultsOf(tester, 'Lyrics online on'));
    expectNoLayoutFaults(faults);
  });
}
