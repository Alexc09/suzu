import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/default_pins.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/library/library_page.dart';
import 'package:music_player/features/styles/label_page.dart';
import 'package:music_player/features/styles/styles_state.dart';
import 'package:music_player/features/styles/styles_tab.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';

/// Widget tests for Library › Styles, the label picker and a label page.
///
/// While analysis runs, the Styles tab shows a spinning progress ring, so
/// `pumpAndSettle` would never return: these tests draw frames with
/// [settle] instead. The ring stops under "Remove animations" (last test).
void main() {
  late AppDatabase db;
  const kpop = LabelKey(LabelKind.style, 'Pop---K-pop');

  setUpAll(loadAppFonts);
  setUp(() => db = inMemoryDatabase());
  tearDown(() => db.close());

  /// Four made-up songs; three analysed, so analysis is "partway".
  Future<void> seed() async {
    final ids = await seedSongs(db, [
      scannedSong(1, title: 'Paper Lanterns', artist: 'Made-up Band'),
      scannedSong(2, title: 'Blue Static', artist: 'Made-up Band'),
      scannedSong(3, title: 'Quiet Harbour', artist: ''),
      scannedSong(4, title: 'Not Yet Heard'),
    ]);
    final random = Random(1);
    await seedAnalysis(
      db,
      ids[0],
      embedding: axisEmbedding(0, random),
      languageCode: 'ja',
    );
    await seedAnalysis(
      db,
      ids[1],
      embedding: axisEmbedding(0, random),
      languageCode: 'ja',
    );
    await seedAnalysis(
      db,
      ids[2],
      embedding: axisEmbedding(1, random),
      styles: const [('Electronic---Ambient', 0.5)],
      hasVocals: false,
      languageCode: null,
    );
  }

  Widget app(
    Widget page, {
    Brightness brightness = Brightness.light,
    double textScale = 1,
    bool disableAnimations = false,
  }) => ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      libraryServiceProvider.overrideWithValue(
        FakeLibraryService(isPermissionGranted: true),
      ),
      playerServiceProvider.overrideWithValue(FakePlayerService()),
      // The default pins were set on an earlier day, so these tests start
      // with nothing pinned (styles_actions_test covers the default pins).
      sharedSettingsStoreProvider.overrideWithValue(
        InMemorySettingsStore({DefaultPinsSeeder.isSeededKey: true}),
      ),
    ],
    child: themedApp(
      page,
      brightness: brightness,
      textScale: textScale,
      disableAnimations: disableAnimations,
    ),
  );

  const stylesTab = LibraryPage(
    stylesTab: StylesTabSliver(),
    initialTab: LibraryTab.styles,
  );

  /// Lets drift queries and the background isolate finish, then draws frames.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  Future<void> show(WidgetTester tester, Widget widget) async {
    usePhoneWindow(tester);
    await tester.runAsync(seed);
    await tester.pumpWidget(widget);
    await settle(tester);
  }

  for (final variant in themeVariants) {
    testWidgets(
      'Styles tab: analysis card, pinned, more styles, languages (${variant.name})',
      (tester) async {
        await show(
          tester,
          app(
            stylesTab,
            brightness: variant.brightness,
            textScale: variant.textScale,
          ),
        );
        expect(find.text('Analysing 3 of 4 songs'), findsOneWidget);
        expect(find.text('Pick labels'), findsOneWidget);
        expect(
          find.text(
            'Nothing pinned. Tap Pick labels to choose the styles you care about.',
          ),
          findsOneWidget,
        );
        expect(find.text('K-pop'), findsOneWidget);
        expect(find.text('2 songs so far'), findsOneWidget);
        await expectAccessibleTapTargets(tester);
      },
    );

    testWidgets('label picker: search and pin (${variant.name})', (
      tester,
    ) async {
      await show(
        tester,
        app(
          stylesTab,
          brightness: variant.brightness,
          textScale: variant.textScale,
        ),
      );
      await tester.tap(find.text('Pick labels'));
      await settle(tester);
      expect(find.text('Most songs'), findsOneWidget);
      await expectAccessibleTapTargets(tester);

      await tester.enterText(find.byType(SearchBar), 'K');
      await tester.pump();
      expect(find.text('1 label'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('K-pop'),
        ),
      );
      await settle(tester);
      final pinned = await tester.runAsync(db.labelQueries.pinnedLabelsInOrder);
      expect([for (final p in pinned!) p.label], ['Pop---K-pop']);
    });

    testWidgets(
      'label page: songs, Play, Pin and the honesty line (${variant.name})',
      (tester) async {
        await show(
          tester,
          app(
            const LabelPage(labelKey: kpop),
            brightness: variant.brightness,
            textScale: variant.textScale,
          ),
        );
        expect(find.text('Pop · 2 songs so far'), findsOneWidget);
        expect(find.text('Blue Static'), findsOneWidget);
        expect(find.text('Paper Lanterns'), findsOneWidget);
        expect(find.text('Play'), findsOneWidget);
        await expectAccessibleTapTargets(tester);
      },
    );
  }

  testWidgets(
    'label page: "Not K-pop" moves the song to "Removed by you" with Undo',
    (tester) async {
      await show(tester, app(const LabelPage(labelKey: kpop)));
      await tester.longPress(find.text('Blue Static'));
      await settle(tester);
      await tester.tap(find.text('Not K-pop'));
      await settle(tester);
      expect(find.text('Removed from K-pop'), findsOneWidget);
      expect(find.text('You said: not K-pop'), findsOneWidget);
      expect(find.text('Put back'), findsOneWidget);
    },
  );

  testWidgets(
    'under "Remove animations" the analysis ring stops, so the tab settles',
    (tester) async {
      await show(tester, app(stylesTab, disableAnimations: true));
      await tester.pumpAndSettle();
      final ring = tester.widget<CircularProgressIndicator>(
        find.byType(CircularProgressIndicator),
      );
      expect(ring.value, 0.75);
    },
  );
}
