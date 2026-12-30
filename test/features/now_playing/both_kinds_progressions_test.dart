import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/list_scrollbar.dart';
import 'package:music_player/features/now_playing/chords/chord_progression_content.dart';
import 'package:music_player/features/now_playing/chords/chord_progression_line.dart';
import 'package:music_player/platform/models.dart';

import '../../core/ui_test_kit.dart';
import 'chords_test_kit.dart';

typedef _Chord = (int?, String, double);

const List<_Chord> _turnaround = [(5, '', 4), (2, 'm', 4), (7, 'm', 4), (0, '', 4)];
const List<_Chord> _royalRoad = [(10, '', 4), (0, '', 4), (9, 'm', 4), (2, 'm', 4)];
const List<_Chord> _axis = [(5, '', 4), (0, '', 4), (2, 'm', 4), (10, '', 4)];
const List<_Chord> _fifties = [(5, '', 4), (2, 'm', 4), (10, '', 4), (0, '', 4)];

/// Nothing in it comes back in the same order.
const List<_Chord> _noLoop = [
  (5, '', 16), (9, 'm', 16), (7, 'm', 16), (10, '', 16), (2, 'm', 16), (0, '', 16), //
];

/// Each of [loops] six times, one after the other, in F major.
SongChords _song(List<List<_Chord>> loops, {ChordModel model = ChordModel.fast}) => madeUpChords([
  for (final loop in loops)
    for (var i = 0; i < 6; i++) ...loop,
], model: model);

SongChords _detailed(List<List<_Chord>> loops) => _song(loops, model: ChordModel.detailed);

final Finder _content = find.byType(ChordProgressionContent);
final Finder _onlyFast = find.text('Detected with Fast chords only');
final Finder _onlyDetailed = find.text('Detected with Detailed chords only');

Finder _spoken(String numbers) => find.descendant(
  of: _content,
  matching: find.bySemanticsLabel(RegExp('^Chord progression: $numbers')),
);

void main() {
  setUpAll(loadAppFonts);

  Future<void> check(
    WidgetTester tester, {
    required SongChords fast,
    required SongChords detailed,
    required Future<void> Function() expectSheet,
    required String line,
  }) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: fast, otherChords: detailed);
    expect(
      find.descendant(of: find.byType(ChordProgressionLine), matching: find.text(line)),
      findsOneWidget,
    );
    await tester.tap(find.byType(ChordProgressionLine));
    await kit.settle();
    await expectSheet();
    expect(tester.takeException(), isNull);
    await kit.close();
  }

  testWidgets(
    'one that both kinds of chords have shows once, without a word about them',
    (tester) => check(
      tester,
      fast: _song([_turnaround, _turnaround]),
      detailed: _detailed([_turnaround, _turnaround]),
      line: '1-6-2-5 · Turnaround',
      expectSheet: () async {
        expect(_spoken('1, 6, 2, 5'), findsOneWidget);
        expect(_onlyFast, findsNothing);
        expect(_onlyDetailed, findsNothing);
      },
    ),
  );

  testWidgets(
    'only the chords that do not show have one: it is in the sheet and the line',
    (tester) => check(
      tester,
      fast: _song([_turnaround, _turnaround]),
      detailed: madeUpChords(_noLoop, model: ChordModel.detailed),
      line: '1-6-2-5 · Turnaround',
      expectSheet: () async {
        expect(_spoken('1, 6, 2, 5'), findsOneWidget);
        expect(_onlyFast, findsOneWidget);
        expect(find.text('No repeating chords detected in this song.'), findsNothing);
      },
    ),
  );

  testWidgets(
    'different ones both show, and each says which chords have it',
    (tester) => check(
      tester,
      fast: _song([_turnaround, _turnaround]),
      detailed: _detailed([_axis, _axis]),
      line: '1-5-6-4 · Axis progression',
      expectSheet: () async {
        expect(_spoken('1, 5, 6, 4'), findsOneWidget);
        expect(_spoken('1, 6, 2, 5'), findsOneWidget);
        expect(_onlyFast, findsOneWidget);
        expect(_onlyDetailed, findsOneWidget);
        expect(
          find.bySemanticsLabel('Each number is a step of the F major scale, so 1 is F.'),
          findsOneWidget,
        );
      },
    ),
  );

  testWidgets(
    'four of them scroll inside the sheet, with a scrollbar',
    (tester) => check(
      tester,
      fast: _song([_turnaround, _royalRoad]),
      detailed: _detailed([_axis, _fifties]),
      line: '1-5-6-4 · Axis progression',
      expectSheet: () async {
        expect(_onlyFast, findsNWidgets(2));
        expect(_onlyDetailed, findsNWidgets(2));
        final screen = tester.getRect(find.byType(MaterialApp));
        final last = find.descendant(of: _content, matching: find.text('All chord progressions'));
        expect(tester.getRect(last).top, greaterThan(screen.bottom), reason: 'below the screen');
        expect(find.ancestor(of: _content, matching: find.byType(ListScrollbar)), findsWidgets);
        await tester.drag(_content, const Offset(0, -900));
        await tester.pumpAndSettle();
        expect(last.hitTestable(), findsOneWidget);
      },
    ),
  );
}
