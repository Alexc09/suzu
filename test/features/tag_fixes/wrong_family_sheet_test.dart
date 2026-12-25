import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/glass/glass.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/tag_fixes/family_fix_flow.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';
import 'fix_view_sheet.dart';

/// "Wrong mood?" and "Wrong instrument?" on a made-up song.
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
      moodHappy: 0.6, // The strongest of the first four: shown, though under 70%.
      moodRelaxed: 0.3,
      soundParty: 0.82,
      soundAcoustic: null, // An older tags file has no score for it.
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
    bool isPageClosed = false,
  }) => ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      libraryServiceProvider.overrideWithValue(
        FakeLibraryService(isPermissionGranted: true),
      ),
    ],
    child: themedApp(
      isPageClosed ? const Scaffold() : Builder(
        builder: (context) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextButton(
                onPressed: () => showFixView(
                  context,
                  (context, onClose) => wrongFamilyTagView(
                    context,
                    songId: songId,
                    family: family,
                    tappedTag: tappedTag,
                    onClose: onClose,
                  ),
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
    testWidgets('mood: the AI\'s moods, the rule and six switches (${variant.name})', (
      tester,
    ) async {
      await open(
        tester,
        app(
          family: TagFamily.mood,
          brightness: variant.brightness,
          textScale: variant.textScale,
        ),
      );
      expect(find.text('Wrong mood?'), findsOneWidget);
      expect(find.text('Paper Lanterns · Made-up Band'), findsOneWidget);
      expect(find.text('Happy · Party'), findsOneWidget);
      expect(
        find.text(
          'A mood shows when the AI is at least 70% sure. The strongest of the first four always '
          'shows. A song that is both Sad and Relaxed shows only Sad.',
        ),
        findsOneWidget,
      );
      expect(find.text('Turn on every mood that fits'), findsOneWidget);
      expect(
        [for (final s in tester.widgetList<GlassSwitch>(find.byType(GlassSwitch))) s.value],
        [false, true, false, false, true, false],
      );
      expect(find.text('The AI: 82% sure'), findsOneWidget);
      expect(find.textContaining('The AI: '), findsNWidgets(5), reason: 'Acoustic has no score');
      expect(find.text('No mood is shown'), findsOneWidget);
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

  bool canSave(WidgetTester tester) =>
      tester.widget<PillButton>(find.widgetWithText(PillButton, 'Save mood')).onPressed != null;

  Future<List<(LabelFixAction, String?)>> savedFixes(WidgetTester tester) async => [
    for (final f in (await tester.runAsync(() => db.tagFamilyFixQueries.fixesForSong(songId)))!)
      (f.action, f.value),
  ];

  testWidgets('moods are saved only with "Save mood", which needs a change', (tester) async {
    await open(tester, app(family: TagFamily.mood));
    expect(canSave(tester), isFalse);
    await tapText(tester, 'Sad');
    expect(canSave(tester), isTrue);
    await tapText(tester, 'Sad');
    expect(canSave(tester), isFalse, reason: 'changed back');
    expect(await savedFixes(tester), isEmpty);

    await tapText(tester, 'None of these / don’t tag');
    expect(tester.widgetList<GlassSwitch>(find.byType(GlassSwitch)).any((s) => s.value), isFalse);
    await tapText(tester, 'Sad');
    await tapText(tester, 'Acoustic');
    await tapText(tester, 'Save mood');
    expect(find.text('Wrong mood?'), findsNothing);
    expect(find.text('Mood set to Sad · Acoustic'), findsOneWidget);
    expect(await savedFixes(tester), [
      (LabelFixAction.clear, null),
      (LabelFixAction.set, 'sad'),
      (LabelFixAction.set, 'acoustic'),
    ]);

    // Song info's Undo: "Back to the AI's guess" with its own Undo.
    await tester.tap(find.text('Back to AI'));
    await settle(tester);
    expect(find.text('Back to the AI’s guess'), findsOneWidget);
    expect(await savedFixes(tester), isEmpty);
    await tester.pumpWidget(app(family: TagFamily.mood, isPageClosed: true));
    expect(find.text('Back to AI'), findsNothing);
    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect(await savedFixes(tester), [
      (LabelFixAction.clear, null),
      (LabelFixAction.set, 'sad'),
      (LabelFixAction.set, 'acoustic'),
    ]);
  });

  testWidgets('saving no mood says so, and Undo brings the AI\'s back', (tester) async {
    await open(tester, app(family: TagFamily.mood));
    await tapText(tester, 'None of these / don’t tag');
    await tapText(tester, 'Save mood');
    expect(find.text('Mood tags removed'), findsOneWidget);
    expect(await savedFixes(tester), [(LabelFixAction.clear, null)]);
    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect(await savedFixes(tester), isEmpty);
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
