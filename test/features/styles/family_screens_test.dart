import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/default_pins.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/library/songs_tab_view_model.dart';
import 'package:music_player/features/library/library_page.dart';
import 'package:music_player/features/styles/label_page.dart';
import 'package:music_player/features/styles/label_picker_sheet.dart';
import 'package:music_player/features/styles/styles_providers.dart';
import 'package:music_player/features/styles/styles_chips.dart';
import 'package:music_player/features/styles/styles_state.dart';
import 'package:music_player/features/styles/styles_tab.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/shared/song_lists/filter_sheet.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';

/// Mood and Instrument labels on the Styles tab, label pages, Pick labels
/// and Filter songs, on three made-up songs.
void main() {
  late AppDatabase db;
  late List<int> ids;
  const acousticMood = LabelKey(LabelKind.mood, 'acoustic');
  const piano = LabelKey(LabelKind.instrument, 'piano');

  setUpAll(loadAppFonts);
  setUp(() => db = inMemoryDatabase());
  tearDown(() => db.close());

  Future<void> seed() async {
    ids = await seedSongs(db, [
      scannedSong(1, title: 'Paper Lanterns'),
      scannedSong(2, title: 'Blue Static'),
      scannedSong(3, title: 'Quiet Harbour'),
    ]);
    final random = Random(1);
    for (final (index, id) in ids.indexed) {
      await seedAnalysis(
        db,
        id,
        embedding: axisEmbedding(index, random),
        styles: [index < 2 ? ('Rock---Acoustic', 0.6) : ('Pop---K-pop', 0.6)],
        soundAcoustic: 0.9,
        soundParty: index == 0 ? 0.8 : 0.1,
        // Violin is never in a song's top 3 of 40, so it is never a tag.
        instrumentScores: instruments({
          'voice': 0.95,
          'strings': 0.7,
          'pad': 0.6,
          'piano': index < 2 ? 0.9 : 0.1,
          'violin': 0.5,
        }),
      );
    }
  }

  Widget app(Widget page, {Brightness brightness = Brightness.light, double textScale = 1}) =>
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
          playerServiceProvider.overrideWithValue(FakePlayerService()),
          sharedSettingsStoreProvider.overrideWithValue(
            InMemorySettingsStore({DefaultPinsSeeder.isSeededKey: true}),
          ),
        ],
        child: themedApp(page, brightness: brightness, textScale: textScale),
      );

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  /// Lets the database and the page work until [finder] finds something, however long that takes on
  /// a busy computer.
  Future<void> pumpUntil(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 300 && finder.evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(finder, findsWidgets);
  }

  Future<void> show(WidgetTester tester, Widget widget) async {
    usePhoneWindow(tester);
    await tester.runAsync(seed);
    await tester.pumpWidget(widget);
    await settle(tester);
  }

  Widget opener(Future<void> Function(BuildContext) onOpen) => Builder(
    builder: (context) => Center(
      child: TextButton(onPressed: () => onOpen(context), child: const Text('Open')),
    ),
  );

  for (final variant in themeVariants) {
    testWidgets('Styles tab: "Moods and instruments" chips (${variant.name})', (tester) async {
      await show(
        tester,
        app(
          const LibraryPage(stylesTab: StylesTabSliver(), initialTab: LibraryTab.styles),
          brightness: variant.brightness,
          textScale: variant.textScale,
        ),
      );
      final heading = find.text('Moods and instruments');
      await tester.scrollUntilVisible(heading, 200, scrollable: find.byType(Scrollable).first);
      await tester.pump();
      expect(heading, findsOneWidget);
      // Each chip shows its name and, smaller, its song count.
      for (final label in ['Acoustic  3', 'Party  1', 'Piano  2']) {
        expect(chipLabelled(label, StylesTagChip), findsOneWidget, reason: label);
      }
      expect(find.bySemanticsLabel('Acoustic, Mood, 3 songs'), findsOneWidget);
      await expectAccessibleTapTargets(tester);
    });
  }

  // The "why" line ("Guessed on your phone…") was dropped from the design on 2026-12-06.
  testWidgets('label pages show the kind and count, with no "why" line', (tester) async {
    await show(tester, app(const LabelPage(labelKey: acousticMood)));
    expect(find.text('Mood · 3 songs'), findsOneWidget);
    expect(find.textContaining('Guessed on your phone'), findsNothing);

    await tester.pumpWidget(app(const LabelPage(labelKey: piano)));
    await settle(tester);
    expect(find.textContaining('Guessed on your phone'), findsNothing);
    expect(find.text('Paper Lanterns'), findsOneWidget);
    expect(find.text('Quiet Harbour'), findsNothing);
  });

  for (final (name, key) in [('an instrument', piano), ('a mood', acousticMood)]) {
    testWidgets('"Not …", Put back, Hide and Pin work for $name', (tester) async {
      await show(tester, app(const SizedBox()));
      final container = ProviderScope.containerOf(tester.element(find.byType(SizedBox)));
      final actions = container.read(stylesActionsProvider);
      Future<StylesState> state() => tester
          .runAsync(() async {
            container.invalidate(stylesStateProvider);
            return container.read(stylesStateProvider.future);
          })
          .then((s) => s!);

      final all = (await state()).songIdsOf(key);
      await tester.runAsync(() => actions.removeSong(ids[0], key));
      var now = await state();
      expect(now.songIdsOf(key), all.skip(1));
      final removed = now.removedByLabel[key]!.single;
      expect(removed.songId, ids[0]);
      await tester.runAsync(() => actions.putBack(removed));
      expect((await state()).songIdsOf(key), all);

      await tester.runAsync(() => actions.pin(key));
      expect((await state()).pinned, [key]);
      final undoHide = await tester.runAsync(() => actions.hide(key));
      now = await state();
      expect(now.isHidden(key), isTrue);
      expect(now.pinned, isEmpty);
      await tester.runAsync(() async => undoHide!());
      now = await state();
      expect(now.isHidden(key), isFalse);
      expect(now.pinned, [key]);
    });
  }

  testWidgets('a mood and an instrument emptied with "Not …" keep their chips', (tester) async {
    await show(
      tester,
      app(const LibraryPage(stylesTab: StylesTabSliver(), initialTab: LibraryTab.styles)),
    );
    final container = ProviderScope.containerOf(tester.element(find.byType(LibraryPage)));
    await tester.runAsync(() async {
      final state = await container.read(stylesStateProvider.future);
      for (final key in [const LabelKey(LabelKind.mood, 'party'), piano]) {
        for (final songId in state.songIdsOf(key)) {
          await container.read(stylesActionsProvider).removeSong(songId, key);
        }
      }
    });
    await settle(tester);
    await tester.scrollUntilVisible(
      find.text('Moods and instruments'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    for (final label in ['Acoustic  3', 'Party  0', 'Piano  0']) {
      expect(chipLabelled(label, StylesTagChip), findsOneWidget, reason: label);
    }
  });

  testWidgets('Pick labels marks each row Style or Mood', (tester) async {
    await show(tester, app(opener(showLabelPickerSheet)));
    await tester.tap(find.text('Open'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'acou');
    await settle(tester);
    final mood = tester.getTopLeft(find.text('Mood'));
    final style = tester.getTopLeft(find.text('Style'));
    expect(mood.dy, lessThan(style.dy)); // The mood has 3 songs, the style 2.
    await expectAccessibleTapTargets(tester);
  });

  for (final variant in themeVariants) {
    testWidgets('Filter songs: Mood and Instruments groups (${variant.name})', (tester) async {
      await show(
        tester,
        app(
          opener((context) => showFilterSheet(context, librarySongFilterScope)),
          brightness: variant.brightness,
          textScale: variant.textScale,
        ),
      );
      await tester.tap(find.text('Open'));
      Finder shown(String text) =>
          text.contains('  ') ? chipLabelled(text, FilterChip) : find.text(text);
      // The groups come once the songs and their tags are read.
      await pumpUntil(tester, find.byWidgetPredicate((widget) => widget is FilterChip));
      await tester.pump(const Duration(seconds: 1)); // The sheet's way up ends.
      for (final text in ['Mood', 'Instruments', 'Party  1', 'Piano  2']) {
        await tester.scrollUntilVisible(shown(text), 100, scrollable: find.byType(Scrollable).last);
        expect(shown(text), findsOneWidget);
      }
      expect(shown('Violin  0'), findsOneWidget);
      await tester.tap(shown('Party  1'));
      await tester.pump();
      // Inside the Instruments group the counts now follow the Party pick.
      expect(shown('Piano  1'), findsOneWidget);
      // A tall window shows the whole sheet, so no chip is cut off by the
      // scroll edge when the touch targets are checked.
      usePhoneWindow(tester, size: const Size(412, 3000));
      await tester.pump();
      await expectAccessibleTapTargets(tester);
    });
  }
}

/// A chip of [type] by its name and small count, written "Piano  2".
Finder chipLabelled(String label, Type type) {
  final [name, count] = label.split('  ');
  return find.ancestor(
    of: find.text(count),
    matching: find.ancestor(of: find.text(name), matching: find.byType(type)),
  );
}
