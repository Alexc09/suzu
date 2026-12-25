import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/glass/glass.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/data/labels/style_catalogue.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/tag_fixes/family_fix_flow.dart';
import 'package:music_player/features/tag_fixes/fix_similar_data.dart';
import 'package:music_player/features/tag_fixes/fix_similar_sheet.dart';
import 'package:music_player/features/tag_fixes/tag_fix.dart';
import 'package:music_player/features/tag_fixes/tag_fix_flow.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';
import '../../features/tag_fixes/fix_view_sheet.dart';
import 'tools_layout_kit.dart';

/// The "Wrong tag?" sheets hold their words in every language, at normal and at large text.
void main() {
  setUpAll(loadAppFonts);

  const lastSong = 6;

  /// Opens a sheet over made-up songs: 1 and 2 are tagged, 3 has no singing, 4 is a mix, 5 is one
  /// long piece, 6 is not analysed.
  Future<ToolsStage> openSheet(
    WidgetTester tester,
    void Function(BuildContext context, List<int> songIds) open,
  ) async {
    final db = inMemoryDatabase();
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(db.close);
    });
    final ids = (await tester.runAsync(() async {
      const longMs = 25 * 60 * 1000;
      final ids = await seedSongs(db, [
        scannedSong(1, title: 'Made-up Lanterns'),
        scannedSong(2, title: 'Made-up Static'),
        scannedSong(3, title: 'Made-up Harbour'),
        scannedSong(4, title: 'Made-up Rainy Day Piano BGM', durationMs: longMs),
        scannedSong(5, title: 'Made-up Concerto in Q', durationMs: longMs),
        scannedSong(lastSong, title: 'Made-up River'),
      ]);
      for (final (index, id) in ids.indexed.take(lastSong - 1)) {
        final isSung = index != 2;
        await seedAnalysis(
          db,
          id,
          embedding: axisEmbedding(0, Random(1)),
          styles: const [('Pop---K-pop', 0.62), ('Stage & Screen---Score', 0.09)],
          languageCode: isSung ? 'km' : null,
          languageProbability: isSung ? 0.41 : null,
          hasVocals: isSung,
          bpm: 123,
          moodHappy: 0.6,
          moodRelaxed: 0.3,
          soundParty: 0.82,
          soundAcoustic: null,
          instrumentScores: instruments({
            'synthesizer': 0.91,
            'drums': 0.64,
            'acousticguitar': 0.5,
            'violin': 0.4,
          }),
        );
      }
      await db.customStatement("UPDATE song_analysis SET musical_key = 'C# major'");
      return ids;
    }))!;
    final stage = ToolsStage(tester);
    await stage.show([
      databaseProvider.overrideWithValue(db),
      libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
      styleCatalogueProvider.overrideWith(
        (ref) => const [
          'Pop---K-pop',
          'Electronic---Synth-pop',
          'Rock---Punk',
          'Stage & Screen---Score',
          'Folk, World, & Country---African',
        ],
      ),
    ], (context) => open(context, ids));
    return stage;
  }

  Future<ToolsStage> openTag(WidgetTester tester, LabelField field, {int song = 1}) => openSheet(
    tester,
    (context, ids) => showFixView(
      context,
      (context, onClose) =>
          wrongTagView(context, songId: ids[song - 1], field: field, onClose: onClose),
    ),
  );

  for (final field in [LabelField.style, LabelField.language]) {
    testWidgets('wrong ${field.name}, and a search without a match', (tester) async {
      final stage = await openTag(tester, field);
      await stage.check('Wrong ${field.name}');
      await stage.type(find.byType(TextField), 'zzz');
      await stage.check('Wrong ${field.name}, no match');
      stage.expectNoFaults();
    });
  }

  for (final (field, song) in [
    (LabelField.language, 3),
    (LabelField.language, lastSong),
    (LabelField.vocals, 1),
    (LabelField.vocals, 3),
    (LabelField.bpm, 1),
    (LabelField.bpm, 4),
    (LabelField.key, 1),
    (LabelField.key, 4),
    (LabelField.longFile, 4),
    (LabelField.longFile, 5),
  ]) {
    testWidgets('wrong ${field.name}, song $song', (tester) async {
      final stage = await openTag(tester, field, song: song);
      await stage.check('Wrong ${field.name} $song');
      stage.expectNoFaults();
    });
  }

  testWidgets('the tempo field shows all three digits at large text', (tester) async {
    final stage = await openTag(tester, LabelField.bpm);
    await stage.lookAt('en', 2);
    final field = tester.renderObject<RenderEditable>(
      find
          .descendant(
            of: find.byType(TextField),
            matching: find.byElementPredicate((element) => element.renderObject is RenderEditable),
          )
          .first,
    );
    expect(field.text!.toPlainText(), '123');
    expect(field.maxScrollExtent, 0);
  });

  for (final family in TagFamily.values) {
    testWidgets('wrong ${family.name}', (tester) async {
      final stage = await openSheet(
        tester,
        (context, ids) => showFixView(
          context,
          (context, onClose) => wrongFamilyTagView(
            context,
            songId: ids.first,
            family: family,
            tappedTag: family == TagFamily.instrument ? 'drums' : null,
            onClose: onClose,
          ),
        ),
      );
      await stage.check('Wrong ${family.name}');
      if (family == TagFamily.mood) {
        await stage.tap(find.byType(GlassSwitch).first);
        await stage.check('Wrong mood, changed');
      }
      stage.expectNoFaults();
    });
  }

  for (final (name, choice) in [
    ('style', const StyleChoice(null)),
    ('language', const LanguageChoice(null)),
    ('voice', const VoiceChoice(hasSinging: false)),
  ]) {
    testWidgets('fix similar songs too: $name', (tester) async {
      final stage = await openSheet(
        tester,
        (context, ids) => showAppBottomSheet<void>(
          context: context,
          builder: (_) => FixSimilarSheet(
            request: SimilarFixRequest(
              fixedSongId: ids[0],
              choice: choice,
              songIds: [ids[1], ids[3], ids[4]],
              aiLanguageCode: 'km',
              aiTopStyle: 'Pop---K-pop',
            ),
          ),
        ),
      );
      await stage.check('Fix similar, $name');
      stage.expectNoFaults();
    });
  }
}
