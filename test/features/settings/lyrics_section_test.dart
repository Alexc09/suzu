import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/glass/glass.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/settings/about_page.dart';
import 'package:music_player/features/settings/lyrics_section.dart';
import 'package:music_player/features/settings/settings_ports.dart';
import 'package:music_player/platform/fake_song_lyrics_service.dart';

import '../../core/ui_test_kit.dart';

void main() {
  late InMemorySettingsStore store;
  late FakeSongLyricsService files;

  setUpAll(loadAppFonts);
  setUp(() {
    store = InMemorySettingsStore();
    files = FakeSongLyricsService();
  });

  Widget app(
    Widget page, {
    Brightness brightness = Brightness.light,
    double textScale = 1,
  }) => ProviderScope(
    overrides: [
      sharedSettingsStoreProvider.overrideWithValue(store),
      settingsLyricsFilesProvider.overrideWithValue(files),
      appVersionProvider.overrideWithValue('1.0.0 (1)'),
    ],
    child: themedApp(page, brightness: brightness, textScale: textScale),
  );

  Widget section() => const SingleChildScrollView(child: LyricsSection());

  for (final variant in themeVariants) {
    testWidgets('Settings › Lyrics in ${variant.name}', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        app(
          section(),
          brightness: variant.brightness,
          textScale: variant.textScale,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Find lyrics online'), findsOneWidget);
      expect(find.text('Off'), findsOneWidget);
      expect(find.text('Show translation'), findsOneWidget);
      expect(find.text('Karaoke (word by word)'), findsOneWidget);
      expect(find.text('Read lyrics files'), findsNothing);
      await expectAccessibleTapTargets(tester);
      final file =
          'goldens/lyrics_section_${variant.name.replaceAll(RegExp('[ %]+'), '_')}.png';
      await expectLater(find.byType(LyricsSection), matchesGoldenFile(file));
    });
  }

  testWidgets('the switches start off, on, on and save each change', (
    tester,
  ) async {
    await tester.pumpWidget(app(section()));
    await tester.pumpAndSettle();
    final switches = tester.widgetList<GlassSwitch>(find.byType(GlassSwitch)).toList();
    expect([for (final s in switches) s.value], [false, true, true]);

    await tester.tap(find.text('Find lyrics online'));
    await tester.pumpAndSettle();
    expect(store.saved['lyrics.onlineLookup'], isTrue);
    expect(
      find.text(
        'Looks up lyrics on LRCLIB when a song has none. This is the only '
        'feature that uses the internet.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Show translation'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Karaoke (word by word)'));
    await tester.pumpAndSettle();
    expect(store.saved['lyrics.showTranslation'], isFalse);
    expect(store.saved['lyrics.karaokeWordByWord'], isFalse);
  });

  testWidgets('Android 10: "Read lyrics files" asks for the music folder', (
    tester,
  ) async {
    files.canReadFiles = false;
    await tester.pumpWidget(app(section()));
    await tester.pumpAndSettle();
    expect(find.text('Read lyrics files'), findsOneWidget);
    await tester.tap(find.text('Read lyrics files'));
    await tester.pumpAndSettle();
    expect(files.canReadFiles, isTrue);
    expect(find.text('Read lyrics files'), findsNothing);
  });

  testWidgets('About credits LRCLIB', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app(const AboutPage()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Lyrics from LRCLIB'), 200);
    expect(find.text('Only when “Find lyrics online” is on'), findsOneWidget);
  });
}
