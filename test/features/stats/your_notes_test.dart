import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/widgets/action_rows.dart';
import 'package:music_player/features/stats/song_and_day.dart';
import 'package:music_player/features/stats/memories_note.dart';
import 'package:music_player/features/stats/memories_view_model.dart';
import 'package:music_player/features/stats/stats_library_cards.dart';
import 'package:music_player/features/stats/your_notes_row.dart';
import 'package:music_player/shared/notes/song_note_sheet.dart';

import '../../app/layout/layout_faults.dart';
import '../../core/ui_test_kit.dart';
import 'memories_test_kit.dart';
import 'your_notes_kit.dart';

/// Your stats › Your notes.
Finder _songAndDay(String title, String day) => find.byWidgetPredicate(
  (widget) => widget is SongAndDay && widget.title == title && widget.day == day,
);

void main() {
  setUpAll(loadAppFonts);

  final three = [
    ('Rain on the window', DateTime(2026, 11, 2, 9)),
    ('Coffee before the exam', DateTime(2026, 11, 28, 23)),
    ('Last train home', DateTime(2025, 12, 24, 20)),
  ];
  final rows = find.byType(YourNotesRow);
  final heading = find.text('Your notes');
  final addRow = find.widgetWithText(ActionRowButton, 'Add a note to the song playing');
  Finder rowOf(String words) => find.ancestor(of: find.text('“$words”'), matching: rows);
  Finder pencilOf(String title) => find.byTooltip('Change the note on $title');
  Finder count(int number) => find.descendant(
    of: find.ancestor(of: heading, matching: find.byType(MergeSemantics)),
    matching: find.text('$number'),
  );

  testWidgets('all notes with their count, the last written first, above Your library', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final kit = YourNotesKit(tester);
    await kit.open(written: three);
    expect(count(3), findsOneWidget);
    expect(
      [for (final row in tester.widgetList<YourNotesRow>(rows)) row.written.note.words],
      ['Coffee before the exam', 'Rain on the window', 'Last train home'],
    );
    expect(_songAndDay('Made-up Garden', 'Nov 28'), findsOneWidget);
    expect(_songAndDay('Made-up Window', 'Dec 24, 2025'), findsOneWidget, reason: 'another year');
    expect(
      tester.getTopLeft(heading).dy,
      greaterThan(tester.getBottomLeft(find.text('Memories')).dy),
    );
    await kit.show(find.byType(LibraryTotalCard));
    expect(
      tester.getTopLeft(find.byType(LibraryTotalCard)).dy,
      greaterThan(tester.getBottomLeft(rows.last).dy),
    );
  });

  testWidgets('a tap plays that song from the list of all songs with notes', (tester) async {
    usePhoneWindow(tester);
    final kit = YourNotesKit(tester);
    await kit.open(written: three);
    await kit.tap(find.text('“Rain on the window”'));
    final play = kit.plays.single;
    expect(play.listName, 'Your notes');
    expect(play.songIds, [kit.ids[1], kit.ids[0], kit.ids[2]]);
    expect(play.startIndex, 1);
    expect(find.byType(SongNoteSheet), findsNothing);
  });

  testWidgets('the pencil changes the note, and Undo brings the words back', (tester) async {
    usePhoneWindow(tester);
    final kit = YourNotesKit(tester);
    await kit.open(written: three);
    await kit.tap(pencilOf('Made-up Garden'));
    expect(find.text('Change note'), findsOneWidget);
    expect(kit.plays, isEmpty);
    await tester.enterText(find.byType(TextField), 'Tea before the exam');
    await kit.tap(find.text('Save'));
    expect(rowOf('Tea before the exam'), findsOneWidget);
    expect(_songAndDay('Made-up Garden', 'Nov 28'), findsOneWidget, reason: 'the day stays');
    await kit.tap(find.text('Undo'));
    expect(rowOf('Coffee before the exam'), findsOneWidget);
    expect(rowOf('Tea before the exam'), findsNothing);
  });

  testWidgets('a deleted note leaves the list and the count, and Undo puts it in its place', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final kit = YourNotesKit(tester);
    await kit.open(written: three);
    await kit.tap(pencilOf('Made-up Kites'));
    await kit.tap(find.text('Delete'));
    expect(rowOf('Rain on the window'), findsNothing);
    expect(count(2), findsOneWidget);
    await kit.tap(find.text('Undo'));
    expect(count(3), findsOneWidget);
    expect(tester.widget<YourNotesRow>(rows.at(1)).written.note.words, 'Rain on the window');
  });

  testWidgets('without notes: the song that plays can get the first one', (tester) async {
    usePhoneWindow(tester);
    final kit = YourNotesKit(tester);
    await kit.open(playing: 2);
    expect(heading, findsOneWidget);
    expect(count(0), findsNothing);
    expect(find.descendant(of: addRow, matching: find.text('Made-up Window')), findsOneWidget);
    expect(
      find.text('A few words about where you were or who you were with. Only you see it.'),
      findsOneWidget,
    );
    await tester.runAsync(() => kit.play(0));
    await kit.settle();
    expect(find.descendant(of: addRow, matching: find.text('Made-up Kites')), findsOneWidget);

    await kit.tap(addRow);
    expect(find.text('Add a note'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'By the sea');
    await kit.tap(find.text('Save'));
    expect(addRow, findsNothing);
    expect(rowOf('By the sea'), findsOneWidget);
    expect(_songAndDay('Made-up Kites', 'Dec 6'), findsOneWidget);
  });

  for (final (what, playing) in [('no song', null), ('a file from another app', -1)]) {
    testWidgets('without notes and with $what playing, the row is off', (tester) async {
      usePhoneWindow(tester);
      final kit = YourNotesKit(tester);
      await kit.open(playing: playing);
      final row = tester.widget<ActionRowButton>(addRow);
      expect(row.onTap, isNull);
      expect(row.subtitle, isNull);
      await kit.tap(addRow);
      expect(find.byType(SongNoteSheet), findsNothing);
      expect(find.textContaining('Only you see it.'), findsOneWidget);
    });
  }

  testWidgets('of 2,000 notes only the rows near the screen are built', (tester) async {
    usePhoneWindow(tester);
    final kit = YourNotesKit(tester);
    await kit.open(
      madeUpNotes: [
        for (var i = 1; i <= 2000; i++)
          madeUpNote(i, 'Made-up Song $i', 'Words $i', DateTime(2026, 12, 1)),
      ],
    );
    final built = find.byType(YourNotesRow, skipOffstage: false);
    expect(find.text('2,000'), findsOneWidget);
    expect(built.evaluate().length, inInclusiveRange(1, 25));

    final position = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    position.jumpTo(position.maxScrollExtent / 2);
    await kit.settle();
    expect(built.evaluate().length, inInclusiveRange(1, 25));
    // Its row in the middle is the one of its number, and plays from there.
    final row = tester.widget<YourNotesRow>(built.at(5));
    row.onPlay();
    expect(kit.plays.single.songIds, hasLength(2000));
    expect(kit.plays.single.songIds[kit.plays.single.startIndex], row.written.song.id);
    expect(kit.plays.single.startIndex, greaterThan(500));
  });

  testWidgets('the list waits for the album above it', (tester) async {
    usePhoneWindow(tester);
    final kit = YourNotesKit(tester);
    final hold = Completer<MemoriesOverview>();
    await kit.open(written: three, hold: hold);
    expect(heading, findsNothing);
    hold.complete(monthsOverview(1));
    await kit.settle();
    expect(find.text('Memories'), findsOneWidget);
    await kit.show(heading);
    expect(heading, findsOneWidget);
  });

  testWidgets('a tap on a note in the album opens the sheet for it', (tester) async {
    usePhoneWindow(tester);
    final kit = YourNotesKit(tester);
    await kit.open(
      written: [('Snow on the way', DateTime(2026, 12, 3))],
      overview: monthsOverview(1),
    );
    await tester.ensureVisible(find.byType(MemoryNote));
    await kit.settle();
    await kit.tap(find.byType(MemoryNote));
    expect(find.text('Change note'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Rain on the way');
    await kit.tap(find.text('Save'));
    expect(
      find.descendant(of: find.byType(MemoryNote), matching: find.text('“Rain on the way”')),
      findsOneWidget,
    );
  });

  testWidgets('a screen reader hears the song and the note, and can use both', (tester) async {
    usePhoneWindow(tester);
    final kit = YourNotesKit(tester);
    final handle = tester.ensureSemantics();
    await kit.open(written: three);
    final row = find.semantics.byLabel('Play Made-up Garden. Your note: Coffee before the exam');
    expect(row, findsOne);
    expect(row.evaluate().single, isSemantics(isButton: true, hasTapAction: true));
    tester.semantics.tap(row);
    expect(kit.plays.single.startIndex, 0);
    expect(tester.getSemantics(heading), isSemantics(isHeader: true, label: 'Your notes\n3'));
    expect(
      tester.getSemantics(pencilOf('Made-up Garden')),
      isSemantics(isButton: true, hasTapAction: true),
    );
    handle.dispose();
    await expectAccessibleTapTargets(tester);
  });

  final long = [
    (
      'Rain on the window, and this one on repeat until the train came and nobody spoke a word all '
          'the way back home to the sea.',
      DateTime(2025, 11, 28),
    ),
    ('Short one', DateTime(2026, 12, 1)),
  ];
  for (final (screen, size) in [
    ('upright', const Size(360, 800)),
    ('sideways', const Size(800, 360)),
  ]) {
    for (final variant in themeVariants) {
      for (final hasNotes in [true, false]) {
        testWidgets('${hasNotes ? 'notes' : 'no notes'} fit: $screen ${variant.name}', (
          tester,
        ) async {
          usePhoneWindow(tester, size: size);
          final kit = YourNotesKit(tester);
          await kit.open(
            written: hasNotes ? long : const [],
            playing: 0,
            brightness: variant.brightness,
            textScale: variant.textScale,
          );
          await kit.show(
            hasNotes ? find.text('“Short one”') : find.textContaining('Only you see it.'),
          );
          expect(tester.takeException(), isNull);
          // A long note is cut after its second line on purpose.
          expect(layoutFaults(tester).where((fault) => !fault.startsWith('cut: "“Rain')), isEmpty);
          if (!hasNotes) return;
          final words = tester.renderObject<RenderParagraph>(
            find.textContaining('Rain on the window', skipOffstage: false),
          );
          final day = tester.renderObject<RenderParagraph>(
            find.text(' · Dec 1', skipOffstage: false),
          );
          expect(day.didExceedMaxLines, isFalse, reason: 'the date shows');
          final lineHeight = 20.25 * variant.textScale;
          expect(words.size.height, lessThanOrEqualTo(2 * lineHeight + 1));
          expect(find.byIcon(AppIcons.edit, skipOffstage: false), findsNWidgets(2));
        });
      }
    }
  }
}
