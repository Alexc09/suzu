import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/tag_fixes/family_fix_flow.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';

/// "Wrong sound tag?" and "Wrong instrument?" on a made-up song.
void main() {
  late AppDatabase db;
  late int songId;

  setUpAll(loadAppFonts);
  setUp(() => db = inMemoryDatabase());
  tearDown(() => db.close());

  Future<void> seed() async {
    songId = (await seedSongs(db, [
      scannedSong(1, title: 'Paper Lanterns', artist: 'Made-up Band'),
    ])).single;
    await seedAnalysis(
      db,
      songId,
      embedding: axisEmbedding(0, Random(1)),
      soundParty: 0.82,
      soundElectronic: 0.70, // Exactly at the 70% cut-off: shown.
      soundAcoustic: 0.12,
      instrumentScores: instruments({
        'synthesizer': 0.91,
        'drums': 0.64,
        'voice': 0.5, // Third place, but not a tag.
        'violin': 0.4, // Fourth: not shown, though over 30%.
      }),
    );
  }

  Widget app({
    required TagFamily family,
    String? tappedTag,
    Brightness brightness = Brightness.light,
    double textScale = 1,
  }) => ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      libraryServiceProvider.overrideWithValue(
        FakeLibraryService(isPermissionGranted: true),
      ),
    ],
    child: themedApp(
      Builder(
        builder: (context) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextButton(
                onPressed: () => showWrongFamilySheet(
                  context,
                  songId: songId,
                  family: family,
                  tappedTag: tappedTag,
                ),
                child: const Text('Open'),
              ),
              // Song info's Undo on a fixed row, which calls this seam.
              TextButton(
                onPressed: () => backToFamilyAiGuess(context, songId: songId, family: family),
                child: const Text('Back to AI'),
              ),
            ],
          ),
        ),
      ),
      brightness: brightness,
      textScale: textScale,
    ),
  );

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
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

  /// Taps the last [text]: a choice comes after the same name in "The AI
  /// guessed".
  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.tap(find.text(text).last);
    await settle(tester);
  }

  for (final variant in themeVariants) {
    testWidgets('sound sheet: guesses, rule and choices (${variant.name})', (
      tester,
    ) async {
      await open(
        tester,
        app(
          family: TagFamily.sound,
          brightness: variant.brightness,
          textScale: variant.textScale,
        ),
      );
      expect(find.text('Wrong sound tag?'), findsOneWidget);
      expect(find.text('Paper Lanterns · Made-up Band'), findsOneWidget);
      expect(find.text('82%'), findsOneWidget);
      expect(find.text('70%'), findsOneWidget);
      expect(find.text('12%'), findsOneWidget);
      expect(find.text('Shown'), findsNWidgets(2));
      expect(find.text('Not shown'), findsOneWidget);
      expect(
        find.text('A sound tag shows when the AI is at least 70% sure.'),
        findsOneWidget,
      );
      expect(find.text('Not Party'), findsOneWidget);
      expect(find.text('Not Electronic'), findsOneWidget);
      expect(find.text('Add a missing one'), findsOneWidget);
      expect(find.text('The AI: 12% sure'), findsOneWidget);
      expect(find.text('No sound tag is shown'), findsOneWidget);
      await expectAccessibleTapTargets(tester);
    });

    testWidgets('instrument sheet: top 3 of 40 and 30% (${variant.name})', (
      tester,
    ) async {
      await open(
        tester,
        app(
          family: TagFamily.instrument,
          tappedTag: 'drums',
          brightness: variant.brightness,
          textScale: variant.textScale,
        ),
      );
      expect(find.text('Wrong instrument?'), findsOneWidget);
      expect(
        find.text(
          'An instrument shows when it is one of the 3 the AI hears most, at 30% or more.',
        ),
        findsOneWidget,
      );
      // Violin is at 40% but fourth of 40: not shown, so it can be added.
      expect(find.text('The AI: 40% sure'), findsOneWidget);
      // The tapped tag comes first.
      final drums = tester.getTopLeft(find.text('No drums')).dy;
      final synth = tester.getTopLeft(find.text('No synth')).dy;
      expect(drums, lessThan(synth));
      await expectAccessibleTapTargets(tester);
    });
  }

  testWidgets('"Not Party" saves the whole list; Song info\'s Undo goes back', (
    tester,
  ) async {
    await open(tester, app(family: TagFamily.sound));
    await tapText(tester, 'Not Party');
    expect(find.text('Party removed'), findsOneWidget);
    var fixes = await tester.runAsync(
      () => db.tagFamilyFixQueries.fixesForSong(songId),
    );
    expect(
      [for (final f in fixes!) (f.action, f.value)],
      [(LabelFixAction.clear, null), (LabelFixAction.set, 'electronic')],
    );

    // Reopened, the sheet has no "Fixed by you" mark (it lives on Song
    // info's row, design) and no "Not Party" choice.
    await tester.tap(find.text('Open'));
    await settle(tester);
    expect(find.text('Fixed by you'), findsNothing);
    expect(find.text('Not Party'), findsNothing);
    Navigator.of(tester.element(find.text('Wrong sound tag?'))).pop();
    await settle(tester);

    await tester.tap(find.text('Back to AI'));
    await settle(tester);
    // "Back to the AI's guess" with no Undo action (design).
    expect(find.text('Back to the AI’s guess'), findsOneWidget);
    expect(find.text('Undo'), findsNothing);
    fixes = await tester.runAsync(
      () => db.tagFamilyFixQueries.fixesForSong(songId),
    );
    expect(fixes, isEmpty);
  });

  testWidgets('adding a missing tag and "None of these" word the snackbar', (
    tester,
  ) async {
    await open(tester, app(family: TagFamily.instrument));
    await tapText(tester, 'Violin');
    expect(find.text('Violin added'), findsOneWidget);
    await tester.tap(find.text('Open'));
    await settle(tester);
    await tapText(tester, 'None of these / don’t tag');
    expect(find.text('Instrument tags removed'), findsOneWidget);
    // The snackbar's Undo brings the earlier fix back.
    await tester.tap(find.text('Undo').last);
    await settle(tester);
    final fixes = await tester.runAsync(
      () => db.tagFamilyFixQueries.fixesForSong(songId),
    );
    expect(
      [for (final f in fixes!) f.value],
      [null, 'synth', 'drums', 'violin'],
    );
  });
}
