import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/glass/glass.dart';
import 'package:music_player/core/widgets/page_bar.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/settings/playback/playback_page.dart';
import 'package:music_player/features/settings/playback/playback_settings.dart';
import 'package:music_player/platform/fake_playback_settings_service.dart';
import 'package:music_player/platform/playback_settings_service.dart';

import '../../../core/ui_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  late FakePlaybackSettingsService player;
  late InMemorySettingsStore store;

  setUp(() {
    player = FakePlaybackSettingsService();
    store = InMemorySettingsStore();
  });

  Widget app({Brightness brightness = Brightness.light, double textScale = 1}) => ProviderScope(
    overrides: [
      sharedSettingsStoreProvider.overrideWithValue(store),
      playbackSettingsServiceProvider.overrideWithValue(player),
    ],
    child: themedApp(const PlaybackPage(), brightness: brightness, textScale: textScale),
  );

  GlassSwitch switchOf(WidgetTester tester, String title) => tester.widget<GlassSwitch>(
    find.descendant(
      of: find.ancestor(of: find.text(title), matching: find.byType(MergeSemantics)),
      matching: find.byType(GlassSwitch),
    ),
  );

  testWidgets('"Last page" stays on one line on a 360 dp phone', (tester) async {
    usePhoneWindow(tester, size: const Size(360, 800));
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Last page'));
    expectTextWhole(tester, find.text('Last page'));
    expect(tester.getSize(find.byType(GlassChoice<StartPage>)).height, 48);
  });

  for (final variant in themeVariants) {
    testWidgets('Playback page in ${variant.name}', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(app(brightness: variant.brightness, textScale: variant.textScale));
      await tester.pumpAndSettle();

      for (final text in [
        'Between songs',
        'Gapless playback',
        'Fade between songs',
        'Songs play one after another.',
        'Fade on pause and play',
        'Starting and stopping',
        'Open the app on',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      await tester.scrollUntilVisible(find.text('Skip silence'), 200);
      expect(find.text('Advanced'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the title starts 68 dp in, like every pushed page (design review C05)', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    final title = find.descendant(of: find.byType(PageBar), matching: find.text('Playback'));
    expect(tester.getTopLeft(title).dx, 68);
  });

  testWidgets('the screen reader hears each heading alone, and each row at its place', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    usePhoneWindow(tester);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    final heading = find.semantics.byLabel('Between songs').evaluate().single;
    expect(heading, isSemantics(isHeader: true));
    expect(
      tester.getSemantics(find.text('Starting and stopping')),
      isSemantics(label: 'Starting and stopping', isHeader: true),
    );
    final read = tester.semantics
        .simulatedAccessibilityTraversal()
        .map((part) => part.label.split('\n').first)
        .toList();
    expect(
      read.sublist(read.indexOf('Between songs')).take(4),
      ['Between songs', 'Gapless playback', 'Fade between songs', 'Fade between songs'],
      reason: 'the row "Fade between songs", then its choice',
    );
    expect(
      tester.getSemantics(find.text('Songs play one after another.')).label,
      'Fade between songs\nSongs play one after another.',
    );
    semantics.dispose();
  });

  testWidgets('switches start at the design defaults', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(switchOf(tester, 'Gapless playback').value, isTrue);
    expect(switchOf(tester, 'Fade on pause and play').value, isFalse);
    expect(switchOf(tester, 'Resume after a call').value, isTrue);
    expect(switchOf(tester, 'Play when headphones are plugged in').value, isFalse);
  });

  testWidgets('picking Short fades and says how', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Short'));
    await tester.pumpAndSettle();

    expect(
      find.text('The end of each song fades out and the next fades in, over 2 seconds.'),
      findsOneWidget,
    );
    expect(player.last!['songFade'], const Duration(seconds: 2));
    expect((await store.read())[PlaybackSettings.songFadeKey], 'short');
  });

  testWidgets('turning a switch off saves it and tells the player', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Gapless playback'));
    await tester.pumpAndSettle();

    expect(switchOf(tester, 'Gapless playback').value, isFalse);
    expect(player.last!['isGapless'], isFalse);
  });

  testWidgets('"Keep the queue" is off until the user switches it on, which the player hears', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Keep the queue'), 200);
    expect(switchOf(tester, 'Keep the queue').value, isFalse);

    await tester.tap(find.text('Keep the queue'));
    await tester.pumpAndSettle();

    expect(switchOf(tester, 'Keep the queue').value, isTrue);
    expect(player.last!['isKeepQueueOn'], isTrue);
    expect((await store.read())[PlaybackSettings.keepQueueKey], isTrue);
  });

  testWidgets('picking a start page says where the app opens next time', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Library'));
    await tester.pumpAndSettle();
    expect(find.text('Next time, the app opens on Library'), findsOneWidget);

    await tester.tap(find.text('Last page'));
    await tester.pumpAndSettle();
    expect(find.text('Next time, the app opens on the page you left'), findsOneWidget);
    expect((await store.read())[PlaybackSettings.startPageKey], 'last');
  });

  testWidgets('shows what was saved', (tester) async {
    usePhoneWindow(tester);
    store = InMemorySettingsStore({
      PlaybackSettings.songFadeKey: 'long',
      PlaybackSettings.skipSilenceKey: true,
    });
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(
      find.text('The end of each song fades out and the next fades in, over 6 seconds.'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(find.text('Skip silence'), 200);
    expect(switchOf(tester, 'Skip silence').value, isTrue);
  });
}
