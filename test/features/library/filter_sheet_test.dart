import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/shared/song_lists/filter_sheet.dart';
import 'package:music_player/shared/song_lists/style_chip_order.dart';
import 'package:music_player/features/library/songs_tab_view_model.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';

/// Filter songs › Style: the chips fill the sheet above the footer, and keep their places while
/// the sheet is open.
void main() {
  late AppDatabase db;

  /// 14 styles, so 12 show and two need a search; the first five have the most songs.
  const styles = [
    'Electronic---Ambient',
    'Electronic---House',
    'Electronic---Techno',
    'Electronic---Trance',
    'Pop---K-pop',
    'Pop---J-pop',
    'Pop---Ballad',
    'Rock---Indie Rock',
    'Rock---Punk',
    'Jazz---Fusion',
    'Classical---Contemporary',
    'Hip Hop---Boom Bap',
    'Folk, World, & Country---Folk',
    'Stage & Screen---Soundtrack',
  ];
  int songsOf(int styleIndex) => styleIndex < 5 ? 3 : (styleIndex < 10 ? 2 : 1);

  /// Ambient songs are sung in Chinese, the rest in Japanese (10), English (8) or Korean (8).
  String languageOf(int styleIndex) =>
      styleIndex == 0 ? 'zh' : const ['en', 'ja', 'ko'][styleIndex % 3];

  setUpAll(loadAppFonts);
  setUp(() => db = inMemoryDatabase());
  tearDown(() => db.close());

  Future<void> seed({required bool hasLanguages}) async {
    final random = Random(3);
    var mediaStoreId = 0;
    for (final (styleIndex, style) in styles.indexed) {
      for (var i = 0; i < songsOf(styleIndex); i++) {
        mediaStoreId++;
        final ids = await seedSongs(db, [scannedSong(mediaStoreId, title: 'Song $mediaStoreId')]);
        await seedAnalysis(
          db,
          ids.single,
          embedding: axisEmbedding(styleIndex % 8, random),
          styles: [(style, 0.8)],
          languageCode: hasLanguages ? languageOf(styleIndex) : null,
        );
      }
    }
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  /// Opens the sheet on a 1080 × 2340 phone, from a page under the app's bottom bars (the shell's
  /// Scaffold extends the page behind the mini player and nav bar, about 180 dp).
  Future<void> openSheet(WidgetTester tester, {bool hasLanguages = true}) async {
    usePhoneWindow(tester, size: const Size(1080, 2340) / 2.625, pixelRatio: 2.625);
    await tester.runAsync(() => seed(hasLanguages: hasLanguages));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
          playerServiceProvider.overrideWithValue(FakePlayerService()),
        ],
        child: themedApp(
          Scaffold(
            extendBody: true,
            // Like the shell's tab navigators, so the sheet opens inside the page's space.
            body: Navigator(
              onGenerateRoute: (_) => MaterialPageRoute<void>(
                builder: (context) => Center(
                  child: TextButton(
                    onPressed: () => showFilterSheet(context, librarySongFilterScope),
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
            bottomNavigationBar: const SizedBox(height: 180),
          ),
        ),
      ),
    );
    await settle(tester);
    await tester.tap(find.text('Open'));
    await settle(tester);
    // The groups come from the database, which takes longer while the computer is busy.
    for (var i = 0; i < 20 && !tester.any(find.text('Voice', skipOffstage: false)); i++) {
      await settle(tester);
    }
  }

  /// A chip by its name and small count, written "Ambient  3".
  Finder chip(String label) {
    final [name, count] = label.split('  ');
    return find.ancestor(
      of: find.text(count),
      matching: find.ancestor(of: find.text(name), matching: find.byType(FilterChip)),
    );
  }

  testWidgets('the content scrolls right down to the footer, with no empty band (R1-B05)', (
    tester,
  ) async {
    await openSheet(tester);
    final content = tester.getRect(find.byType(SingleChildScrollView));
    final footerTop = tester.getTopLeft(find.text('Clear all')).dy;
    expect(footerTop - content.bottom, lessThan(40));
    expect(tester.takeException(), isNull);
  });

  for (final hasLanguages in [true, false]) {
    testWidgets(
      'the heading Language sung ${hasLanguages ? 'has its chips' : 'goes with its chips'}',
      (tester) async {
        await openSheet(tester, hasLanguages: hasLanguages);
        expect(
          find.text('Language sung', skipOffstage: false),
          hasLanguages ? findsOneWidget : findsNothing,
        );
        expect(find.text('Voice', skipOffstage: false), findsOneWidget);
      },
    );
  }

  testWidgets('typing a genre shows its styles, by the plain name and by the old one', (
    tester,
  ) async {
    await openSheet(tester);
    for (final typed in ['film, games', 'Stage & Screen']) {
      await tester.enterText(find.byType(TextField).first, typed);
      await settle(tester);
      expect(chip('Soundtrack  1'), findsOneWidget, reason: typed);
      expect(chip('House  3'), findsNothing, reason: typed);
    }
  });

  testWidgets('picking a chip leaves every chip where it was (R1-B06)', (tester) async {
    await openSheet(tester);
    // Biggest first, ties by name: Ambient, House, K-pop, Techno, Trance, then the 2-song ones.
    final labels = ['Ambient  3', 'House  3', 'K-pop  3', 'Trance  3', 'J-pop  2', 'Fusion  2'];
    final before = {for (final label in labels) label: tester.getTopLeft(chip(label))};
    final techno = tester.getTopLeft(chip('Techno  3'));

    await tester.tap(chip('Techno  3'));
    await tester.pump();

    for (final label in labels) {
      expect(tester.getTopLeft(chip(label)), before[label], reason: label);
    }
    expect(tester.getTopLeft(chip('Techno  3')), techno);
    expect(tester.widget<FilterChip>(chip('Techno  3')).selected, isTrue);
  });

  testWidgets('a picked chip keeps its width, so the chips after it stay put (R3-B03)', (
    tester,
  ) async {
    await openSheet(tester);
    // Ambient is the first chip; a tick used to widen it and push the rest of the row along.
    final ambient = tester.getRect(chip('Ambient  3'));
    final house = tester.getTopLeft(chip('House  3'));

    await tester.tap(chip('Ambient  3'));
    await settle(tester);

    expect(tester.widget<FilterChip>(chip('Ambient  3')).selected, isTrue);
    expect(tester.getRect(chip('Ambient  3')), ambient);
    expect(tester.getTopLeft(chip('House  3')), house);
    // The pick shows as the fill only: no tick, and no blank tick space on unpicked chips.
    expect(find.descendant(of: chip('Ambient  3'), matching: find.byType(Icon)), findsNothing);
    expect(find.descendant(of: chip('House  3'), matching: find.byType(Icon)), findsNothing);
  });

  testWidgets('a pick that makes a count shorter moves no chip of another group', (tester) async {
    await openSheet(tester);
    Offset place(String language) {
      final name = find.text(language);
      return tester.getTopLeft(find.ancestor(of: name, matching: find.byType(FilterChip)));
    }

    await tester.ensureVisible(chip('Japanese  10'));
    await tester.ensureVisible(chip('K-pop  3'));
    await tester.pump();
    final languages = ['English', 'Korean', 'Chinese'];
    // Only the places beside each other: the sheet may scroll.
    Map<String, Offset> places() => {
      for (final language in languages) language: place(language) - place('Japanese'),
    };
    final before = places();
    await tester.tap(chip('K-pop  3'));
    await tester.pump();
    // Japanese has 3 songs now, not 10. The screen reader hears only the new count.
    expect(chip('Japanese  3'), findsOneWidget);
    expect(tester.getSemantics(chip('Japanese  3')).label, isNot(contains('10')));
    expect(places(), before);
  });

  testWidgets('picking a style keeps the language chips in their order (R2-G03)', (tester) async {
    await openSheet(tester);
    final languages = ['Japanese', 'English', 'Korean', 'Chinese'];
    Finder languageChip(String name) =>
        find.ancestor(of: find.text(name), matching: find.byType(FilterChip));
    // Reading order: row by row, left to right. Only a chip's width changes with its count.
    List<String> shownOrder() {
      final at = {for (final name in languages) name: tester.getTopLeft(languageChip(name))};
      return [...languages]..sort((a, b) {
        final byRow = at[a]!.dy.compareTo(at[b]!.dy);
        return byRow != 0 ? byRow : at[a]!.dx.compareTo(at[b]!.dx);
      });
    }

    expect(shownOrder(), languages, reason: 'most songs first when the sheet opens');
    final firstChip = tester.getTopLeft(languageChip('Japanese'));

    await tester.tap(chip('Ambient  3'));
    await tester.pump();

    expect(shownOrder(), languages);
    expect(tester.getTopLeft(languageChip('Japanese')), firstChip);
    expect(chip('Chinese  3'), findsOneWidget, reason: 'only the counts change');
    expect(chip('Japanese  0'), findsOneWidget);
  });

  group('style chip order', () {
    final counts = {'A---One': 1, 'A---Two': 5, 'A---Three': 5, 'A---Four': 2};
    final all = counts.keys.toList();

    test('picked styles first, then the biggest, ties by name', () {
      expect(
        styleChipsAtOpen(allStyles: all, counts: counts, picked: {'A---One'}, biggestCount: 2),
        ['A---One', 'A---Three', 'A---Two'],
      );
    });

    test('a style picked from a search joins at the front; the rest keep their places', () {
      expect(styleChipsShown(['A---Two', 'A---Four'], {'A---Four', 'A---One'}), [
        'A---One',
        'A---Two',
        'A---Four',
      ]);
    });
  });
}
