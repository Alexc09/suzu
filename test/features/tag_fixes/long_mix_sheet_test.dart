import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/labels/style_catalogue.dart';
import 'package:music_player/data/logic/long_mix.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/tag_fixes/tag_fix_flow.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';
import 'fix_view_sheet.dart';

/// "Wrong tag?" › "Mix or one piece?" and "Wrong tempo?" on a mix (design §1k). Made-up names.
void main() {
  late AppDatabase db;
  late List<int> ids;

  setUpAll(loadAppFonts);
  setUp(() => db = inMemoryDatabase());
  tearDown(() => db.close());

  Future<void> seed() async {
    ids = await seedSongs(db, [
      scannedSong(1, title: 'Rainy Day Piano BGM', durationMs: 25 * 60 * 1000),
      scannedSong(2, title: 'Made-up Concerto in Q', durationMs: 25 * 60 * 1000),
      // Not analysed yet.
      scannedSong(3, title: 'Made-up Night Drive Mix', durationMs: 25 * 60 * 1000),
    ]);
    final random = Random(2);
    for (final id in ids.take(2)) {
      await seedAnalysis(db, id, embedding: axisEmbedding(0, random), bpm: 128);
    }
  }

  Widget app(
    int Function() songId,
    LabelField field, {
    ({String name, Brightness brightness, double textScale})? variant,
    bool isInSongInfo = false,
  }) => ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
      styleCatalogueProvider.overrideWith((ref) => const ['Pop---K-pop']),
    ],
    child: themedApp(
      Builder(
        builder: (context) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextButton(
                onPressed: () => (isInSongInfo ? showFixViewInSongInfo : showFixView)(
                  context,
                  (context, onClose) =>
                      wrongTagView(context, songId: songId(), field: field, onClose: onClose),
                ),
                child: const Text('Open'),
              ),
              TextButton(
                onPressed: () => backToTagAiGuess(context, songId: songId(), field: field),
                child: const Text('Back to guess'),
              ),
            ],
          ),
        ),
      ),
      brightness: variant?.brightness ?? Brightness.light,
      textScale: variant?.textScale ?? 1,
    ),
  );

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  Future<void> open(WidgetTester tester, Widget widget) async {
    usePhoneWindow(tester);
    await tester.runAsync(seed);
    await tester.pumpWidget(widget);
    await tester.tap(find.text('Open'));
    await settle(tester);
  }

  Future<List<LabelFix>> fixesOf(WidgetTester tester, int songId) async =>
      (await tester.runAsync(() => db.labelQueries.fixesForSong(songId)))!;

  for (final variant in themeVariants) {
    testWidgets('"Mix or one piece?" says what the app guessed and why (${variant.name})', (
      tester,
    ) async {
      await open(tester, app(() => ids[0], LabelField.longFile, variant: variant));
      expect(find.text('Mix or one piece?'), findsOneWidget);
      expect(find.text('The app guessed'), findsOneWidget);
      expect(find.text('Mix of many songs'), findsOneWidget);
      expect(find.text('Over 20 minutes, and “BGM” is in its name.'), findsOneWidget);
      // A rule guessed, not the AI: no sparkle, and the rule's answer says so.
      expect(find.byIcon(AppIcons.autoAwesome), findsNothing);
      expect(find.byIcon(AppIcons.queueMusic), findsOneWidget);
      expect(
        find.textContaining('The app’s guess · Many songs in one file.'),
        findsOneWidget,
      );
      expect(find.textContaining('The app’s guess'), findsOneWidget);
      expect(find.text('This is a mix'), findsOneWidget);
      expect(find.text('This is one piece'), findsOneWidget);
      expect(find.text('None of these / don’t tag'), findsNothing);
      await expectAccessibleTapTargets(tester);
    });
  }

  testWidgets('"This is one piece" saves at once with Undo; Undo takes it back', (tester) async {
    await open(tester, app(() => ids[0], LabelField.longFile));
    await tester.tap(find.text('This is one piece'));
    await settle(tester);
    expect(find.text('Mix or one piece?'), findsNothing);
    expect(find.text('Marked as one piece'), findsOneWidget);
    final saved = (await fixesOf(tester, ids[0])).single;
    expect((saved.field, saved.value), (LabelField.longFile, LongFileValue.onePiece));

    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect(await fixesOf(tester, ids[0]), isEmpty);
  });

  testWidgets('in Song info, "Marked as one piece" and its Undo show over the open sheet', (
    tester,
  ) async {
    await open(tester, app(() => ids[0], LabelField.longFile, isInSongInfo: true));
    await tester.tap(find.text('This is one piece'));
    await settle(tester);
    expect(find.text(fakeSongInfoText), findsOneWidget);
    expect(find.text('Marked as one piece').hitTestable(), findsOneWidget);
    expect((await fixesOf(tester, ids[0])).single.value, LongFileValue.onePiece);

    await tester.tap(find.text('Undo').hitTestable());
    await settle(tester);
    expect(await fixesOf(tester, ids[0]), isEmpty);
    expect(find.text(fakeSongInfoText), findsOneWidget);
  });

  testWidgets('a long piece without a mix word can be marked a mix, and taken back', (
    tester,
  ) async {
    await open(tester, app(() => ids[1], LabelField.longFile));
    expect(find.text('One piece'), findsOneWidget);
    expect(find.text('Over 20 minutes, but no word like “mix” in its name.'), findsOneWidget);
    expect(find.byIcon(AppIcons.audioFile), findsOneWidget);
    expect(find.textContaining('The app’s guess · One long song or piece.'), findsOneWidget);
    await tester.tap(find.text('This is a mix'));
    await settle(tester);
    expect(find.text('Marked as a mix'), findsOneWidget);
    expect((await fixesOf(tester, ids[1])).single.value, LongFileValue.mix);

    await tester.tap(find.text('Back to guess'));
    await settle(tester);
    expect(await fixesOf(tester, ids[1]), isEmpty);
    expect(find.text('Back to the app’s guess'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect((await fixesOf(tester, ids[1])).single.value, LongFileValue.mix);
  });

  testWidgets('"Mix or one piece?" works before the song is analysed', (tester) async {
    await open(tester, app(() => ids[2], LabelField.longFile));
    expect(find.text('Mix of many songs'), findsOneWidget);
    expect(find.text('Over 20 minutes, and “Mix” is in its name.'), findsOneWidget);
    await tester.tap(find.text('This is one piece'));
    await settle(tester);
    expect(find.text('Marked as one piece'), findsOneWidget);
    expect((await fixesOf(tester, ids[2])).single.value, LongFileValue.onePiece);

    await tester.tap(find.text('Back to guess'));
    await settle(tester);
    expect(await fixesOf(tester, ids[2]), isEmpty);
  });

  testWidgets('"Wrong tempo?" on a mix says Mix and what the middle part had', (tester) async {
    await open(tester, app(() => ids[0], LabelField.bpm));
    expect(find.text('Mix (changes from song to song)'), findsOneWidget);
    expect(find.text('For the middle 10 minutes it heard 128 BPM.'), findsOneWidget);
    // The BPM box starts at that number, so a DJ mix gets one tempo with one tap.
    await tester.ensureVisible(find.text('Save tempo'));
    await tester.tap(find.text('Save tempo'));
    await settle(tester);
    expect((await fixesOf(tester, ids[0])).single.value, '128');
  });
}
