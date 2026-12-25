import 'dart:math';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/labels/style_catalogue.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/tag_fixes/tag_fix.dart';
import 'package:music_player/features/tag_fixes/tag_fix_actions.dart';
import 'package:music_player/features/tag_fixes/tag_fix_flow.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';
import 'fix_view_sheet.dart';

/// The real actions on the in-memory database, except that "similar songs"
/// is a fixed answer: the real one needs sound mixes built in an isolate.
class _FixedSimilarActions extends TagFixActions {
  _FixedSimilarActions(
    super.db,
    super.labels,
    super.sound,
    super.facts,
    super.library,
    this.similar,
  );
  final List<int> similar;

  @override
  Future<List<int>> similarSongs(int songId, TagChoice choice) async =>
      removesTag(choice) ? similar : const [];
}

void main() {
  late AppDatabase db;
  late List<int> ids;

  setUpAll(loadAppFonts);
  setUp(() => db = inMemoryDatabase());
  tearDown(() => db.close());

  Future<void> seed({bool hasLanguages = true}) async {
    ids = await seedSongs(db, [
      scannedSong(1, title: 'Paper Lanterns', artist: 'Made-up Band'),
      scannedSong(2, title: 'Blue Static', artist: 'Made-up Band'),
      scannedSong(3, title: 'Quiet Harbour', artist: ''),
    ]);
    final random = Random(1);
    for (final id in ids) {
      await seedAnalysis(
        db,
        id,
        embedding: axisEmbedding(0, random),
        styles: const [('Pop---K-pop', 0.62), ('Electronic---Synth-pop', 0.09)],
        languageCode: hasLanguages ? 'km' : null,
        languageProbability: hasLanguages ? 0.41 : null,
      );
    }
    await seedAnalysis(
      db,
      (await seedSongs(db, [scannedSong(4, title: 'Slow River')])).single,
      embedding: axisEmbedding(1, random),
      styles: const [('Classical---Ballad', 0.8)],
      languageCode: hasLanguages ? 'ko' : null,
    );
    await (db.update(db.songAnalysis)..where((a) => a.songId.equals(ids[0]))).write(
      const SongAnalysisCompanion(bpm: Value(123), musicalKey: Value('C# major')),
    );
  }

  Widget app({
    required LabelField field,
    Brightness brightness = Brightness.light,
    double textScale = 1,
    bool isPageClosed = false,
    List<int>? similar,
  }) => ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
      if (similar != null)
        tagFixActionsProvider.overrideWith(
          (ref) => _FixedSimilarActions(
            ref.watch(databaseProvider),
            ref.watch(labelsRepositoryProvider),
            ref.watch(soundRepositoryProvider),
            ref.watch(songFactsRepositoryProvider),
            ref.watch(libraryRepositoryProvider),
            similar,
          ),
        ),
      // A short made-up style list instead of the bundled file.
      styleCatalogueProvider.overrideWith(
        (ref) => const [
          'Pop---K-pop',
          'Electronic---Synth-pop',
          'Rock---Punk',
          'Stage & Screen---Score',
        ],
      ),
    ],
    child: themedApp(
      isPageClosed
          ? const Scaffold()
          : Builder(
              builder: (context) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton(
                      onPressed: () => showFixView(
                        context,
                        (context, onClose) =>
                            wrongTagView(context, songId: ids[0], field: field, onClose: onClose),
                      ),
                      child: const Text('Open'),
                    ),
                    // Song info's Undo on a fixed row, which calls this seam.
                    TextButton(
                      onPressed: () => backToTagAiGuess(context, songId: ids[0], field: field),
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

  /// Lets drift queries finish (they need real async), then draws frames.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  Future<void> open(WidgetTester tester, Widget widget, {bool hasLanguages = true}) async {
    usePhoneWindow(tester);
    await tester.runAsync(() => seed(hasLanguages: hasLanguages));
    await tester.pumpWidget(widget);
    await tester.tap(find.text('Open'));
    await settle(tester);
  }

  Future<List<LabelFix>> fixesOf(WidgetTester tester, int songId) async =>
      (await tester.runAsync(() => db.labelQueries.fixesForSong(songId)))!;

  const titles = {
    LabelField.style: 'Wrong style?',
    LabelField.language: 'Wrong language?',
    LabelField.vocals: 'Singing or instrumental?',
    LabelField.bpm: 'Wrong tempo?',
    LabelField.key: 'Wrong key?',
  };

  for (final variant in themeVariants) {
    // "Mix or one piece?" has its own test (long_mix_sheet_test.dart).
    for (final field in titles.keys) {
      testWidgets('${titles[field]} shows the AI guess and the answers (${variant.name})', (
        tester,
      ) async {
        await open(
          tester,
          app(field: field, brightness: variant.brightness, textScale: variant.textScale),
        );
        expect(find.text(titles[field]!), findsOneWidget);
        expect(find.text('Paper Lanterns · Made-up Band'), findsOneWidget);
        expect(find.text('The AI guessed'), findsOneWidget);
        expect(find.text('Pick the right answer'), findsOneWidget);
        await expectAccessibleTapTargets(tester);
      });
    }
  }

  testWidgets('style: the AI guesses with percent, then picking one saves it with Undo', (
    tester,
  ) async {
    await open(tester, app(field: LabelField.style));
    expect(find.text('62%'), findsOneWidget);
    expect(find.text('Songs show under each guess of 10% or more.'), findsOneWidget);
    expect(find.text('Pop · AI guess, 62% · 3 songs'), findsOneWidget);

    await tester.tap(find.text('Ballad'));
    await settle(tester);
    expect(find.text('Wrong style?'), findsNothing);
    expect(find.text('Style set to Ballad'), findsOneWidget);
    expect(
      currentChoice(LabelField.style, [
        for (final f in await fixesOf(tester, ids[0])) UserLabelFixFromRow(f).fix,
      ]),
      const StyleChoice('Classical---Ballad'),
    );

    // Reopened, the sheet has no "Fixed by you" mark (it lives on Song
    // info's row, design). Song info's Undo goes back to the AI's guess.
    await tester.tap(find.text('Open'));
    await settle(tester);
    expect(find.text('Fixed by you'), findsNothing);
    Navigator.of(tester.element(find.text('Wrong style?'))).pop();
    await settle(tester);
    await tester.tap(find.text('Back to AI'));
    await settle(tester);
    expect(await fixesOf(tester, ids[0]), isEmpty);
    expect(find.text('Back to the AI’s guess'), findsOneWidget);

    // The page is gone, the message is still there.
    await tester.pumpWidget(app(field: LabelField.style, isPageClosed: true));
    expect(find.text('Back to AI'), findsNothing);
    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect((await fixesOf(tester, ids[0])).last.value, 'Classical---Ballad');
    expect(tester.takeException(), isNull);
  });

  testWidgets('a second fast tap on the mark keeps the message whose Undo works', (tester) async {
    await open(tester, app(field: LabelField.style));
    await tester.tap(find.text('Ballad'));
    await settle(tester);
    await tester.tap(find.text('Back to AI'));
    await tester.tap(find.text('Back to AI'));
    await settle(tester);
    expect(find.text('Back to the AI’s guess'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect((await fixesOf(tester, ids[0])).last.value, 'Classical---Ballad');
  });

  testWidgets('style search: a genre is found by its old name and shows its plain one', (
    tester,
  ) async {
    await open(tester, app(field: LabelField.style));
    await tester.enterText(find.byType(TextField).first, 'Stage & Screen');
    await settle(tester);
    expect(find.text('Film, games and stage'), findsWidgets);
    expect(find.text('Score'), findsOneWidget);
  });

  testWidgets('style search: no match says the AI only knows a fixed list', (tester) async {
    await open(tester, app(field: LabelField.style));
    await tester.enterText(find.byType(TextField), 'zz');
    await tester.pump();
    expect(
      find.text('Nothing starts with “zz”. The AI only knows a fixed list of styles.'),
      findsOneWidget,
    );
  });

  testWidgets('language: with nothing to offer and nothing typed, no "Nothing starts with"', (
    tester,
  ) async {
    await open(tester, app(field: LabelField.language), hasLanguages: false);
    expect(find.text('Wrong language?'), findsOneWidget);
    expect(find.textContaining('Nothing starts with'), findsNothing);
    await tester.enterText(find.byType(TextField), 'zz');
    await tester.pump();
    expect(
      find.text('Nothing starts with “zz”. The AI only knows a fixed list of languages.'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField), '');
    await tester.pump();
    expect(find.textContaining('Nothing starts with'), findsNothing);
  });

  testWidgets('removing a tag offers "Fix similar songs too?"; unticked songs are left out', (
    tester,
  ) async {
    await open(tester, app(field: LabelField.language, similar: [2, 3]));
    expect(find.text('Khmer'), findsWidgets);
    expect(find.text('41% sure, too unsure to show'), findsOneWidget);

    await tester.tap(find.text('None of these / don’t tag'));
    await settle(tester);
    expect(find.text('Fix similar songs too?'), findsOneWidget);
    expect(
      find.text(
        '2 songs that sound like this are also tagged Khmer. Khmer will be removed from them.',
      ),
      findsOneWidget,
    );
    expect(find.text('Tagged Khmer, 41% sure'), findsNWidgets(2));
    expect(find.text('Fix 2 songs'), findsOneWidget);
    await expectAccessibleTapTargets(tester);

    await tester.tap(find.text('Quiet Harbour'));
    await tester.pump();
    expect(find.text('Fix 1 song'), findsOneWidget);
    await tester.tap(find.text('Fix 1 song'));
    await settle(tester);

    expect(find.text('Fixed 1 more song'), findsOneWidget);
    expect(await fixesOf(tester, ids[1]), hasLength(1));
    expect(await fixesOf(tester, ids[2]), isEmpty);
  });

  testWidgets('tempo: "Half" fills the field and "Save tempo" saves it', (tester) async {
    await open(tester, app(field: LabelField.bpm));
    expect(find.text('Tempo 123 BPM (medium)'), findsOneWidget);
    await tester.tap(find.text('Half: 62 BPM'));
    await tester.pump();
    await tester.ensureVisible(find.text('Save tempo'));
    await tester.tap(find.text('Save tempo'));
    await settle(tester);
    expect(find.text('Tempo set to 62 BPM'), findsOneWidget);
    final saved = await fixesOf(tester, ids[0]);
    expect(saved.single.value, '62');
  });

  testWidgets('voice: Instrumental says it also removes the language', (tester) async {
    await open(tester, app(field: LabelField.vocals));
    expect(find.text('Also removes the language (Khmer)'), findsOneWidget);
    await tester.tap(find.text('Instrumental'));
    await settle(tester);
    expect(find.text('Marked Instrumental'), findsOneWidget);
  });
}

/// A stored fix as the pure rules read it.
extension type UserLabelFixFromRow(LabelFix row) {
  UserLabelFix get fix =>
      UserLabelFix(songId: row.songId, field: row.field, action: row.action, value: row.value);
}
