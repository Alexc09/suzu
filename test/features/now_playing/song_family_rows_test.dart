import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/features/now_playing/song_family_rows.dart';

import '../../core/ui_test_kit.dart';

/// Song info's "Sound" and "Instruments" rows and the "Add …" links.
void main() {
  setUpAll(loadAppFonts);

  SongFamilyTagView view(
    TagFamily family, {
    List<String> aiTags = const [],
    List<String> tags = const [],
    bool isFixed = false,
    bool hasScores = true,
  }) => SongFamilyTagView(
    family: family,
    hasScores: hasScores,
    aiTags: aiTags,
    tags: tags,
    scoreByTag: const {},
    isFixed: isFixed,
  );

  Future<List<String?>> show(
    WidgetTester tester,
    List<SongFamilyTagView> views, {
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
              for (final v in views)
                ?songFamilyRow(
                  family: v.family,
                  view: v,
                  onWrong: (tag) => taps.add('${v.family.name}:$tag'),
                  onUndo: () => taps.add('undo:${v.family.name}'),
                ),
              ?addFamilyTagLinks(
                views: views,
                onAdd: (family) => taps.add('add:${family.name}'),
              ),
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
    testWidgets('tags are chips; the row has Wrong? (${variant.name})', (
      tester,
    ) async {
      final taps = await show(
        tester,
        [
          view(
            TagFamily.sound,
            aiTags: ['party', 'electronic'],
            tags: ['party', 'electronic'],
          ),
          view(
            TagFamily.instrument,
            aiTags: ['synth', 'drums'],
            tags: ['synth', 'drums'],
          ),
        ],
        brightness: variant.brightness,
        textScale: variant.textScale,
      );
      expect(find.text('Sound'), findsOneWidget);
      expect(find.text('Instruments'), findsOneWidget);
      for (final name in ['Party', 'Electronic', 'Synth', 'Drums']) {
        expect(find.text(name), findsOneWidget);
      }
      expect(find.text('Wrong?'), findsNWidgets(2));
      expect(find.text('Add a sound tag'), findsNothing);
      await expectAccessibleTapTargets(tester);

      await tester.tap(find.text('Drums'));
      await tester.tap(find.text('Wrong?').first);
      expect(taps, ['instrument:drums', 'sound:null']);
      expect(find.bySemanticsLabel('Party. Wrong? Change it'), findsOneWidget);
    });
  }

  testWidgets('no tag hides the row and offers "Add …" instead', (
    tester,
  ) async {
    final taps = await show(tester, [
      view(TagFamily.sound),
      view(TagFamily.instrument, aiTags: ['piano'], tags: ['piano']),
    ]);
    expect(find.text('Sound'), findsNothing);
    expect(find.text('Piano'), findsOneWidget);
    expect(find.text('Add an instrument'), findsNothing);
    await tester.tap(find.text('Add a sound tag'));
    expect(taps, ['add:sound']);
  });

  testWidgets('a song without scores offers nothing to add', (tester) async {
    await show(tester, [
      view(TagFamily.sound, hasScores: false),
      view(TagFamily.instrument, hasScores: false),
    ]);
    expect(find.byType(TextButton), findsNothing);
  });

  testWidgets('a fix that emptied the row shows None, Fixed by you and Undo', (
    tester,
  ) async {
    final taps = await show(tester, [
      view(TagFamily.sound, aiTags: ['party'], isFixed: true),
      view(TagFamily.instrument),
    ]);
    expect(find.text('None'), findsOneWidget);
    expect(find.text('Fixed by you'), findsOneWidget);
    expect(find.text('AI said: Party'), findsOneWidget);
    expect(find.text('Change'), findsOneWidget);
    expect(find.text('Add a sound tag'), findsNothing);
    expect(find.text('Add an instrument'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    expect(taps, ['undo:sound']);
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
      final taps = await show(tester, [
        view(TagFamily.sound, aiTags: ['party'], tags: ['party']),
      ]);
      final chip = find.ancestor(of: find.text('Party'), matching: find.byType(Material)).first;
      final (above, below) = await tapsAbove(tester, chip, taps);
      expect((above, below), (1, 1));
    });

    testWidgets('Wrong?', (tester) async {
      final taps = await show(tester, [
        view(TagFamily.sound, aiTags: ['party'], tags: ['party']),
      ]);
      final button = find.ancestor(of: find.text('Wrong?'), matching: find.byType(TextButton));
      final (above, below) = await tapsAbove(tester, button, taps);
      expect((above, below), (1, 1));
    });

    testWidgets('Undo', (tester) async {
      final taps = await show(tester, [
        view(TagFamily.sound, aiTags: ['party'], isFixed: true),
      ]);
      final button = find.ancestor(of: find.text('Undo'), matching: find.byType(TextButton));
      final (above, below) = await tapsAbove(tester, button, taps);
      expect((above, below), (1, 1));
    });
  });
}
