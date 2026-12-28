import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/stats/memories_section.dart';
import 'package:music_player/features/stats/memories_view_model.dart';
import 'package:music_player/features/stats/stats_page.dart';
import 'package:music_player/features/stats/your_notes_row.dart';

import '../../core/ui_test_kit.dart';
import '../../features/stats/memories_test_kit.dart';
import '../../features/stats/your_notes_kit.dart';
import 'tools_layout_kit.dart';

/// Memories and "Your notes" in Your stats hold their words in every language, at normal and at
/// large text.
void main() {
  setUpAll(loadAppFonts);

  /// A month, or a week, with every line: time, the song on repeat, a note, first heard songs.
  MemoryPage fullPage(MemoryPeriod period) => madeUpPage(
    hours: 31,
    repeated: madeUpSong(7, 'Made-up Lily', 6),
    repeatedOn: period.firstDay.add(const Duration(days: 4)),
    firstHeardCount: 28,
  );
  // Without "Made-up", so that a cut date after the title counts as a fault.
  final note = madeUpNote(
    5,
    'Paper Lanterns',
    'Rain on the window until the train came.',
    DateTime(2026, 12, 3, 20),
  );
  final YearAgo yearAgo = (
    day: DateTime(2025, 12, 6),
    song: madeUpSong(3, 'Made-up Garden', 4),
    queue: [madeUpSong(3, 'Made-up Garden', 4)],
    note: madeUpNote(3, 'Made-up Garden', 'Last page written!', DateTime(2025, 12, 6, 18)).note,
  );

  final states = <String, MadeUpMemories Function()>{
    'month with every line': () =>
        MadeUpMemories(overview: monthsOverview(5), pageOf: fullPage, notes: [note]),
    'first week': () => MadeUpMemories(
      overview: madeUpOverview(age: MemoryAge.underAMonth, periods: [weekBack(0)]),
      pageOf: (_) => madeUpPage(hours: 0, minutes: 40, firstHeardCount: 14),
    ),
    'last week': () => MadeUpMemories(
      overview: madeUpOverview(age: MemoryAge.underAMonth, periods: [weekBack(1)]),
      pageOf: fullPage,
    ),
    'a year ago with a note': () => MadeUpMemories(
      overview: monthsOverview(13, age: MemoryAge.overAYear),
      pageOf: fullPage,
      yearAgo: yearAgo,
    ),
    'empty': () => MadeUpMemories(
      overview: madeUpOverview(age: MemoryAge.noPlays, periods: const []),
    ),
    'songs gone': () => MadeUpMemories(
      overview: monthsOverview(2),
      pageOf: (_) => madeUpPage(mostPlayed: const [], firstHeardCount: 0),
    ),
  };
  for (final MapEntry(key: name, value: make) in states.entries) {
    testWidgets('Memories: $name', (tester) async {
      final stage = ToolsStage(tester);
      await stage.show(
        make().overrides,
        (context) => unawaited(
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => Scaffold(
                body: SafeArea(
                  child: SingleChildScrollView(child: MemoriesSection(onNote: (_) {})),
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.text('Memories'), findsOneWidget);
      await stage.check('Memories $name');
      stage.expectNoFaults();
    });
  }

  // A note's own words may end in "…": the long one holds "Made-up".
  for (final (name, written) in [
    (
      'with notes',
      [
        ('Rain on the window', DateTime(2026, 11, 2, 9)),
        ('Coffee at Made-up station', DateTime(2026, 11, 28, 23)),
        ('Last train home', DateTime(2025, 12, 24, 20)),
      ],
    ),
    ('without notes', const <(String, DateTime)>[]),
  ]) {
    testWidgets('Your notes $name', (tester) async {
      final kit = YourNotesKit(tester);
      await kit.seed(written: written, playing: 0);
      final stage = ToolsStage(tester);
      await stage.show(
        kit.overrides(),
        (context) => unawaited(
          Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const StatsPage())),
        ),
      );
      expect(find.text('Your notes', skipOffstage: false), findsOneWidget);
      expect(find.byType(YourNotesRow, skipOffstage: false), findsNWidgets(written.length));
      await stage.check('Your notes $name');
      stage.expectNoFaults();
    });
  }
}
