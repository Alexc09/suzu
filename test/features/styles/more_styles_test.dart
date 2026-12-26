import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/default_pins.dart';
import 'package:music_player/data/settings/key_value_settings.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/library/library_page.dart';
import 'package:music_player/features/library/library_tabs_row.dart';
import 'package:music_player/features/styles/styles_chips.dart';
import 'package:music_player/features/styles/styles_providers.dart';
import 'package:music_player/features/styles/styles_sort.dart';
import 'package:music_player/features/styles/styles_state.dart';
import 'package:music_player/features/styles/styles_tab.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';
import '../analysis_fakes.dart';

/// Library › Styles › More styles (Sort styles sheet, the bar that sticks while the full list is
/// open) and holding a language chip to hide it (design changes of 2026-12-06 evening).
void main() {
  group('sortStyles', () {
    LabelWithCount style(String label, int count) =>
        LabelWithCount(LabelKey(LabelKind.style, label), count);
    final styles = [
      style('Electronic---House', 2),
      style('Pop---K-pop', 5),
      style('Rock---Indie Rock', 3),
      style('Pop---J-pop', 2),
      style('Electronic---Techno', 4),
    ];
    String name(LabelWithCount s) => s.key.label.split('---').last;
    List<String> order(StylesSort sort) => [
      for (final s in sortStyles(styles, sort, name)) name(s),
    ];

    test('Most songs: biggest first, ties by name', () {
      expect(order(StylesSort.mostSongs), ['K-pop', 'Techno', 'Indie Rock', 'House', 'J-pop']);
    });
    test('Fewest songs: smallest first, ties by name', () {
      expect(order(StylesSort.fewestSongs), ['House', 'J-pop', 'Indie Rock', 'Techno', 'K-pop']);
    });
    test('A to Z: by name', () {
      expect(order(StylesSort.aToZ), ['House', 'Indie Rock', 'J-pop', 'K-pop', 'Techno']);
    });
    test('By style family: families by their biggest style, biggest first inside', () {
      // Pop (K-pop 5) before Electronic (Techno 4) before Rock (Indie Rock 3).
      expect(order(StylesSort.byFamily), ['K-pop', 'J-pop', 'Techno', 'House', 'Indie Rock']);
    });
  });

  group('StylesSortStore', () {
    test('reads Most songs when nothing or something unknown is saved', () async {
      final settings = KeyValueSettings(InMemorySettingsStore());
      final store = StylesSortStore(settings);
      expect(await store.read(), StylesSort.mostSongs);
      await settings.write(StylesSortStore.sortKey, 'loudest');
      expect(await store.read(), StylesSort.mostSongs);
      await store.save(StylesSort.byFamily);
      expect(await store.read(), StylesSort.byFamily);
    });
  });

  test('the order follows a restore without a restart', () async {
    final settings = InMemorySettingsStore({StylesSortStore.sortKey: 'aToZ'});
    final container = ProviderContainer(
      overrides: [sharedSettingsStoreProvider.overrideWithValue(settings)],
    );
    addTearDown(container.dispose);
    container.listen(stylesSortProvider, (_, _) {});
    await pumpEventQueue();
    expect(container.read(stylesSortProvider), StylesSort.aToZ);
    settings.saved[StylesSortStore.sortKey] = 'byFamily';
    container.invalidate(keyValueSettingsProvider); // As a restore does.
    await pumpEventQueue();
    expect(container.read(stylesSortProvider), StylesSort.byFamily);
  });

  group('Styles tab', () {
    late AppDatabase db;
    late InMemorySettingsStore settings;

    setUpAll(loadAppFonts);
    setUp(() {
      db = inMemoryDatabase();
      settings = InMemorySettingsStore({DefaultPinsSeeder.isSeededKey: true});
    });
    tearDown(() => db.close());

    /// Eight made-up styles (K-pop 3 songs, J-pop 2, the rest 1) over 11 songs; 4 sung in
    /// Japanese, the rest in Korean.
    Future<void> seed() async {
      const styles = [
        'Pop---K-pop',
        'Pop---K-pop',
        'Pop---K-pop',
        'Pop---J-pop',
        'Pop---J-pop',
        'Electronic---House',
        'Electronic---Techno',
        'Rock---Indie Rock',
        'Jazz---Fusion',
        'Classical---Baroque',
        'Hip Hop---Trap',
      ];
      final ids = await seedSongs(db, [
        for (var i = 0; i < styles.length; i++) scannedSong(i + 1, title: 'Made-up Song $i'),
      ]);
      final random = Random(1);
      for (var i = 0; i < styles.length; i++) {
        await seedAnalysis(
          db,
          ids[i],
          embedding: axisEmbedding(i % 4, random),
          styles: [(styles[i], 0.5)],
          languageCode: i < 4 ? 'ja' : 'ko',
        );
      }
    }

    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await tester.pump(const Duration(milliseconds: 300));
      }
    }

    Future<void> show(WidgetTester tester) async {
      usePhoneWindow(tester);
      await tester.runAsync(seed);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...FakeAnalysis(doneProgress(11)).overrides,
            databaseProvider.overrideWithValue(db),
            libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
            playerServiceProvider.overrideWithValue(FakePlayerService()),
            sharedSettingsStoreProvider.overrideWithValue(settings),
          ],
          child: themedApp(
            const LibraryPage(stylesTab: StylesTabSliver(), initialTab: LibraryTab.styles),
          ),
        ),
      );
      await settle(tester);
    }

    double top(WidgetTester tester, String text) => tester.getTopLeft(find.text(text)).dy;

    testWidgets('no "why" lines; Sort says Most songs; Show all has no "by group"', (tester) async {
      await show(tester);
      expect(find.textContaining('Guessed on your phone'), findsNothing);
      expect(find.textContaining('top 3 guesses'), findsNothing);
      expect(find.bySemanticsLabel('Sort styles: Most songs. Change'), findsOneWidget);
      expect(top(tester, 'K-pop'), lessThan(top(tester, 'J-pop')));
      await tester.scrollUntilVisible(
        find.text('Show all 8 styles'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Show all 8 styles'), findsOneWidget);
      await expectAccessibleTapTargets(tester);
    });

    testWidgets('Sort styles: A to Z reorders the list, closes the sheet and is saved', (
      tester,
    ) async {
      await show(tester);
      await tester.tap(find.bySemanticsLabel('Sort styles: Most songs. Change'));
      await settle(tester);
      expect(find.text('Sort styles'), findsOneWidget);
      expect(find.text('For More styles on the Styles tab'), findsOneWidget);
      for (final hint in [
        'Biggest styles first',
        'Smallest styles first',
        'By name',
        'Grouped, like Pop or Classical',
      ]) {
        expect(find.text(hint), findsOneWidget);
      }
      await expectAccessibleTapTargets(tester);
      await tester.tap(find.text('A to Z'));
      await settle(tester);
      expect(find.text('Sort styles'), findsNothing);
      expect(find.bySemanticsLabel('Sort styles: A to Z. Change'), findsOneWidget);
      // A to Z: Baroque, Fusion, House, Indie Rock, J-pop, K-pop (the first 6).
      expect(top(tester, 'Baroque'), lessThan(top(tester, 'Fusion')));
      expect(top(tester, 'J-pop'), lessThan(top(tester, 'K-pop')));
      expect(find.text('Trap'), findsNothing);
      expect(await settings.read(), containsPair(StylesSortStore.sortKey, 'aToZ'));
    });

    testWidgets('By style family shows group headings and "Show all 8 styles, by group"', (
      tester,
    ) async {
      settings = InMemorySettingsStore({
        DefaultPinsSeeder.isSeededKey: true,
        StylesSortStore.sortKey: 'byFamily',
      });
      await show(tester);
      expect(find.bySemanticsLabel('Sort styles: By style family. Change'), findsOneWidget);
      // The headings and the rows under them: Pop (K-pop, J-pop) first.
      // The first "Pop" is the heading; each row also names its family under it.
      final popHeading = find.text('Pop').first;
      expect(
        tester.widget<Text>(popHeading).style?.color,
        Theme.of(tester.element(popHeading)).colorScheme.primary,
      );
      expect(tester.getTopLeft(popHeading).dy, lessThan(top(tester, 'K-pop')));
      await tester.scrollUntilVisible(
        find.text('Show all 8 styles, by group'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Show all 8 styles, by group'), findsOneWidget);
    });

    testWidgets('the open list has a bar with Sort and Show fewer that sticks under the tabs', (
      tester,
    ) async {
      await show(tester);
      // A short window, so the open list is long enough to scroll its heading under the tabs.
      usePhoneWindow(tester, size: const Size(412, 600));
      await settle(tester);
      await tester.scrollUntilVisible(
        find.text('Show all 8 styles'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Show all 8 styles'));
      await settle(tester);
      // The bar's Show fewer and the one under the list.
      expect(find.text('Show fewer'), findsNWidgets(2));
      expect(find.text('Trap'), findsOneWidget);
      // At 412 dp with Sort's label the bar's title shows whole (design review A05: "More s…").
      expectTextWhole(tester, find.text('More styles'));
      final tabsBottom = tester.getBottomLeft(find.byType(LibraryTabsRow)).dy;
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
      await settle(tester);
      final barTop = tester.getTopLeft(find.text('Show fewer').first).dy;
      expect(barTop, greaterThanOrEqualTo(tabsBottom), reason: 'the bar sits under the tabs');
      expect(barTop, lessThan(tabsBottom + 60), reason: 'the bar stuck right under the tabs');

      await tester.tap(find.text('Show fewer').first);
      await settle(tester);
      expect(find.text('Show fewer'), findsNothing);
      expect(find.text('Trap'), findsNothing);
      // Folded, with the More styles heading back near the tabs.
      final headingTop = tester.getTopLeft(find.text('More styles')).dy;
      expect(headingTop, greaterThanOrEqualTo(tabsBottom));
      expect(headingTop, lessThan(tabsBottom + 60));
    });

    /// Taps "Not …" for every song of [key], as its page does.
    Future<void> empty(WidgetTester tester, LabelKey key) async {
      final container = ProviderScope.containerOf(tester.element(find.byType(LibraryPage)));
      await tester.runAsync(() async {
        final state = await container.read(stylesStateProvider.future);
        for (final songId in state.songIdsOf(key)) {
          await container.read(stylesActionsProvider).removeSong(songId, key);
        }
      });
      await settle(tester);
    }

    testWidgets('the screen reader hears styles, Sort and Show fewer as buttons', (tester) async {
      final semantics = tester.ensureSemantics();
      await show(tester);
      await tester.scrollUntilVisible(
        find.text('Show all 8 styles'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Show all 8 styles'));
      await settle(tester);
      final button = isSemantics(isButton: true, hasTapAction: true);
      expect(tester.getSemantics(find.text('Show fewer').first), button);
      expect(tester.getSemantics(find.text('Most songs')), button);
      expect(tester.getSemantics(find.text('Trap')), button);
      semantics.dispose();
    });

    testWidgets('a style emptied with "Not K-pop" stays, and its songs can be put back', (
      tester,
    ) async {
      await show(tester);
      await empty(tester, const LabelKey(LabelKind.style, 'Pop---K-pop'));
      final showAll = find.text('Show all 8 styles');
      await tester.scrollUntilVisible(showAll, 200, scrollable: find.byType(Scrollable).first);
      await tester.tap(showAll);
      await settle(tester);
      await tester.scrollUntilVisible(
        find.text('K-pop'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      expect(find.text('No songs'), findsOneWidget);

      await tester.tap(find.text('K-pop'));
      await settle(tester);
      expect(find.text('Removed by you'), findsOneWidget);
      await tester.tap(find.text('Put back').first);
      await settle(tester);
      expect(find.text('Pop · 1 song'), findsOneWidget);
    });

    testWidgets('an emptied language stays too, and holding it promises no songs', (tester) async {
      await show(tester);
      await empty(tester, const LabelKey(LabelKind.language, 'ja'));
      await tester.scrollUntilVisible(
        find.text('Hold a language to hide it.'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      final japanese = find.ancestor(
        of: find.text('Japanese'),
        matching: find.byType(LanguageHoldChip),
      );
      expect(find.descendant(of: japanese, matching: find.text('0')), findsOneWidget);

      final gesture = await tester.startGesture(tester.getCenter(japanese));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Hid “Japanese”.'), findsOneWidget);
      await gesture.up();
      await settle(tester);
      expect(japanese, findsNothing);
      expect(find.text('Hidden by you'), findsOneWidget);
    });

    testWidgets('holding a language chip hides it, with a message and Undo', (tester) async {
      await show(tester);
      final japanese = find.ancestor(
        of: find.text('Japanese'),
        matching: find.byType(LanguageHoldChip),
      );
      await tester.scrollUntilVisible(
        find.text('Hold a language to hide it.'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(japanese, findsOneWidget);

      final gesture = await tester.startGesture(tester.getCenter(japanese));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Hid “Japanese”. Its 4 songs stay.'), findsOneWidget);
      await gesture.up();
      await settle(tester);
      expect(japanese, findsNothing);
      expect(find.text('Hidden by you'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await settle(tester);
      expect(find.text('Hidden by you'), findsNothing);
      expect(japanese, findsOneWidget);
    });

    testWidgets('leaving the page while the chip fades still hides it, and Undo shows it again', (
      tester,
    ) async {
      await show(tester);
      final japanese = find.ancestor(
        of: find.text('Japanese'),
        matching: find.byType(LanguageHoldChip),
      );
      await tester.scrollUntilVisible(
        find.text('Hold a language to hide it.'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      final labels = ProviderScope.containerOf(
        tester.element(japanese),
      ).read(labelsRepositoryProvider);
      Future<int> hiddenCount() async =>
          (await tester.runAsync(() async => (await labels.allFixes()).length))!;
      final gesture = await tester.startGesture(tester.getCenter(japanese));
      await tester.pump(const Duration(milliseconds: 600));
      await gesture.up();
      unawaited(
        tester
            .state<NavigatorState>(find.byType(Navigator).first)
            .pushReplacement(
              PageRouteBuilder<void>(
                transitionDuration: Duration.zero,
                pageBuilder: (_, _, _) => const Scaffold(),
              ),
            ),
      );
      await tester.pump();
      await tester.pump();
      expect(japanese, findsNothing);
      await settle(tester);
      expect(await hiddenCount(), 1);
      await tester.tap(find.text('Undo'));
      await settle(tester);
      expect(await hiddenCount(), 0);
    });

    testWidgets('Undo before letting go keeps the language', (tester) async {
      await show(tester);
      final korean = find.ancestor(
        of: find.text('Korean'),
        matching: find.byType(LanguageHoldChip),
      );
      await tester.scrollUntilVisible(
        find.text('Hold a language to hide it.'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      final gesture = await tester.startGesture(tester.getCenter(korean));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 400)); // the snackbar slides in
      await tester.tap(find.text('Undo'));
      await gesture.up();
      await settle(tester);
      expect(korean, findsOneWidget);
      expect(find.text('Hidden by you'), findsNothing);
    });
  });
}
