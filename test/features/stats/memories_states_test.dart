import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/stats/memories_view_model.dart';

import '../../app/layout/layout_faults.dart';
import '../../core/ui_test_kit.dart';
import 'memories_test_kit.dart';

/// Every state of Memories holds its words, light and dark, upright and sideways, at normal and at
/// large text. With LAYOUT_PICTURES set it also takes a picture of each (`layout_faults.dart`).
void main() {
  setUpAll(loadAppFonts);

  const longTitle = 'Made-up 【手描き】ワールドイズマイン【PV】 with a very long name that goes on and on';
  final note = madeUpNote(
    5,
    'Made-up Window',
    'Rain on the window, and this one on repeat until the train came.',
    DateTime(2026, 11, 28, 20),
  );
  final noteOfYearAgo = madeUpNote(
    3,
    longTitle,
    'Last page written! Played it all the way home.',
    DateTime(2025, 12, 6, 18),
  );

  YearAgo yearAgo({required bool hasNote}) {
    final queue = [madeUpSong(3, longTitle, 4), madeUpSong(1, 'Made-up Kites', 2)];
    return (
      day: DateTime(2025, 12, 6),
      song: queue.first,
      queue: queue,
      note: hasNote ? noteOfYearAgo.note : null,
    );
  }

  MemoryPage usualPage(MemoryPeriod period) => madeUpPage(
    hours: period.contains(DateTime(2026, 12, 6)) ? 9 : 31,
    repeated: madeUpSong(7, 'Made-up Lily', 6),
    repeatedOn: period.firstDay.add(const Duration(days: 4)),
    firstHeardCount: period.contains(DateTime(2026, 12, 6)) ? 2 : 8,
  );

  final weeks = madeUpOverview(
    age: MemoryAge.underAMonth,
    periods: [for (var i = 0; i < 4; i++) weekBack(i)],
  );
  final states = <String, MadeUpMemories Function()>{
    'no plays': () => MadeUpMemories(
      overview: madeUpOverview(age: MemoryAge.noPlays, periods: const []),
    ),
    'first week': () => MadeUpMemories(
      overview: madeUpOverview(age: MemoryAge.underAMonth, periods: [weekBack(0)]),
      pageOf: (_) => madeUpPage(hours: 0, minutes: 40, firstHeardCount: 14),
    ),
    'weeks': () => MadeUpMemories(overview: weeks, pageOf: usualPage),
    'first month': () => MadeUpMemories(
      overview: monthsOverview(1),
      pageOf: (_) => madeUpPage(firstHeardCount: 214),
    ),
    'months': () => MadeUpMemories(overview: monthsOverview(5), pageOf: usualPage, notes: [note]),
    'year ago with a note': () => MadeUpMemories(
      overview: monthsOverview(13, age: MemoryAge.overAYear),
      pageOf: usualPage,
      notes: [note],
      yearAgo: yearAgo(hasNote: true),
    ),
    'year ago': () => MadeUpMemories(
      overview: monthsOverview(13, age: MemoryAge.overAYear),
      pageOf: usualPage,
      yearAgo: yearAgo(hasNote: false),
    ),
    'songs gone': () => MadeUpMemories(
      overview: monthsOverview(2),
      pageOf: (_) => madeUpPage(mostPlayed: const [], firstHeardCount: 0),
    ),
    '40 months': () => MadeUpMemories(
      overview: monthsOverview(40, age: MemoryAge.overAYear),
      pageOf: (_) => madeUpPage(mostPlayed: [madeUpSong(3, longTitle, 1)]),
    ),
    'page error': () => MadeUpMemories(
      overview: monthsOverview(2),
      pageOf: (_) => throw StateError('made-up failure'),
    ),
  };

  for (final MapEntry(key: name, value: make) in states.entries) {
    for (final (screen, size) in [
      ('upright', const Size(360, 800)),
      ('412', const Size(412, 915)),
      ('sideways', const Size(800, 360)),
    ]) {
      for (final brightness in Brightness.values) {
        for (final textScale in [1.0, largeTextScale]) {
          final what = '$name ${brightness.name} $screen ${(textScale * 100).round()}%';
          testWidgets(what, (tester) async {
            usePhoneWindow(tester, size: size, pixelRatio: 3);
            // Tests draw shadows as hard blocks. The test must set it back itself.
            debugDisableShadows = false;
            await tester.pumpWidget(make().section(brightness: brightness, textScale: textScale));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            expect(find.text('Memories'), findsOneWidget);
            expect(layoutFaults(tester), isEmpty);
            await takeLayoutPicture(tester, 'album-$what');
            final scroll = find.byWidgetPredicate(
              (widget) => widget is Scrollable && widget.axisDirection == AxisDirection.down,
            );
            final position = tester.state<ScrollableState>(scroll).position;
            if (position.maxScrollExtent > 0) {
              position.jumpTo(position.maxScrollExtent);
              await tester.pumpAndSettle();
              await takeLayoutPicture(tester, 'album-$what end');
            }
            debugDisableShadows = true;
          });
        }
      }
    }
  }

  testWidgets('taps are large enough and named', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(states['year ago with a note']!().section(onNote: (_) {}));
    await tester.pumpAndSettle();
    await expectAccessibleTapTargets(tester);
  });
}
