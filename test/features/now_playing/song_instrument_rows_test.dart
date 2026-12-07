import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/features/now_playing/song_instrument_rows.dart';

import '../../core/ui_test_kit.dart';

/// Song info's "Instruments" row and "Add an instrument".
void main() {
  setUpAll(loadAppFonts);

  SongFamilyTagView view({
    List<String> aiTags = const [],
    List<String> tags = const [],
    bool isFixed = false,
    bool hasScores = true,
  }) => SongFamilyTagView(
    family: TagFamily.instrument,
    hasScores: hasScores,
    aiTags: aiTags,
    tags: tags,
    scoreByTag: const {},
    isFixed: isFixed,
  );

  Future<List<String?>> show(
    WidgetTester tester,
    SongFamilyTagView view, {
    Brightness brightness = Brightness.light,
    double textScale = 1,
  }) async {
    final taps = <String?>[];
    usePhoneWindow(tester);
    await tester.pumpWidget(
      themedApp(
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              ?songInstrumentsRow(
                view: view,
                onWrong: (tag) => taps.add('wrong:$tag'),
                onUndo: () => taps.add('undo'),
              ),
              ?addInstrumentLink(view: view, onAdd: () => taps.add('add')),
            ],
          ),
        ),
        brightness: brightness,
        textScale: textScale,
      ),
    );
    return taps;
  }

  for (final variant in themeVariants) {
    testWidgets('instruments are chips; the row has Wrong? (${variant.name})', (tester) async {
      final taps = await show(
        tester,
        view(aiTags: ['synth', 'drums'], tags: ['synth', 'drums']),
        brightness: variant.brightness,
        textScale: variant.textScale,
      );
      expect(find.text('Instruments'), findsOneWidget);
      expect(find.text('Synth'), findsOneWidget);
      expect(find.text('Add an instrument'), findsNothing);
      await expectAccessibleTapTargets(tester);

      await tester.tap(find.text('Drums'));
      await tester.tap(find.text('Wrong?'));
      expect(taps, ['wrong:drums', 'wrong:null']);
      expect(find.bySemanticsLabel('Synth. Wrong? Change it'), findsOneWidget);
      expect(find.bySemanticsLabel('Instruments are wrong? Change it'), findsOneWidget);
    });
  }

  testWidgets('no instrument hides the row and offers "Add an instrument"', (tester) async {
    final taps = await show(tester, view());
    expect(find.text('Instruments'), findsNothing);
    await tester.tap(find.text('Add an instrument'));
    expect(taps, ['add']);
  });

  testWidgets('a song without scores offers nothing to add', (tester) async {
    await show(tester, view(hasScores: false));
    expect(find.byType(TextButton), findsNothing);
  });

  testWidgets('a fix that emptied the row shows None, Fixed by you and Undo', (tester) async {
    final taps = await show(tester, view(aiTags: ['piano'], isFixed: true));
    expect(find.text('None'), findsOneWidget);
    expect(find.text('Fixed by you'), findsOneWidget);
    expect(find.text('AI said: Piano'), findsOneWidget);
    expect(find.text('Change'), findsOneWidget);
    expect(find.text('Add an instrument'), findsNothing);
    await tester.tap(find.text('Undo'));
    expect(taps, ['undo']);
  });

  group('touch areas are 48 dp while the look stays 32 dp', () {
    /// Taps [reach] dp above and below the vertical edges of [finder] and returns what each hit.
    Future<(int, int)> tapsAbove(WidgetTester tester, Finder finder, List<String?> taps) async {
      final rect = tester.getRect(finder);
      expect(rect.height, 32, reason: 'the layout is the design’s 32');
      final before = taps.length;
      await tester.tapAt(Offset(rect.center.dx, rect.top - 7));
      final above = taps.length - before;
      await tester.tapAt(Offset(rect.center.dx, rect.bottom + 7));
      final below = taps.length - before - above;
      await tester.tapAt(Offset(rect.center.dx, rect.top - 12));
      await tester.tapAt(Offset(rect.center.dx, rect.bottom + 12));
      expect(taps.length - before - above - below, 0, reason: 'beyond 48 dp nothing is hit');
      return (above, below);
    }

    testWidgets('a tag chip', (tester) async {
      final taps = await show(tester, view(aiTags: ['piano'], tags: ['piano']));
      final chip = find.ancestor(of: find.text('Piano'), matching: find.byType(Material)).first;
      final (above, below) = await tapsAbove(tester, chip, taps);
      expect((above, below), (1, 1));
    });

    testWidgets('Wrong?', (tester) async {
      final taps = await show(tester, view(aiTags: ['piano'], tags: ['piano']));
      final button = find.ancestor(of: find.text('Wrong?'), matching: find.byType(TextButton));
      final (above, below) = await tapsAbove(tester, button, taps);
      expect((above, below), (1, 1));
    });

    testWidgets('Undo', (tester) async {
      final taps = await show(tester, view(aiTags: ['piano'], isFixed: true));
      final button = find.ancestor(of: find.text('Undo'), matching: find.byType(TextButton));
      final (above, below) = await tapsAbove(tester, button, taps);
      expect((above, below), (1, 1));
    });
  });
}
