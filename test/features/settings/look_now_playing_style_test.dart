import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/now_playing_style_picker.dart';
import 'package:music_player/data/settings/now_playing_style.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/settings/look_section.dart';

import '../../core/ui_test_kit.dart';

/// Settings › Look has the Now playing style picker (design `set-np-style`), the same four
/// styles as the Now playing sheet, saved under `nowPlaying.style`.
void main() {
  setUpAll(loadAppFonts);

  Future<InMemorySettingsStore> open(WidgetTester tester, [Map<String, Object?>? saved]) async {
    final store = InMemorySettingsStore(saved ?? {});
    usePhoneWindow(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedSettingsStoreProvider.overrideWithValue(store)],
        child: themedApp(const Scaffold(body: SingleChildScrollView(child: LookSection()))),
      ),
    );
    await tester.pumpAndSettle();
    return store;
  }

  testWidgets('shows the row with the four styles, 8 apart', (tester) async {
    await open(tester);
    expect(find.text('Now playing style'), findsOneWidget);
    expect(find.text('How the player screen looks'), findsOneWidget);
    for (final name in ['Big cover', 'Blurred cover', 'Minimal', 'Lyrics first']) {
      expect(find.text(name), findsOneWidget);
    }
    expect(tester.widget<NowPlayingStylePicker>(find.byType(NowPlayingStylePicker)).gap, 8);
  });

  testWidgets('a pick changes the style and saves it', (tester) async {
    final store = await open(tester);
    await tester.tap(find.text('Minimal'));
    await tester.pumpAndSettle();
    expect(store.saved[NowPlayingStyleStore.key], 'minimal');
    final container = ProviderScope.containerOf(tester.element(find.byType(LookSection)));
    expect(container.read(nowPlayingStyleProvider), NowPlayingStyle.minimal);
  });

  testWidgets('the saved style shows as picked', (tester) async {
    await open(tester, {NowPlayingStyleStore.key: 'lyricsFirst'});
    bool? isChecked(String label) => tester
        .widget<Semantics>(
          find.byWidgetPredicate((w) => w is Semantics && w.properties.label == label),
        )
        .properties
        .checked;
    expect(isChecked('Lyrics first'), isTrue);
    expect(isChecked('Big cover'), isFalse);
  });
}
