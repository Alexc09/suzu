import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/song_note_providers.dart';
import 'package:music_player/features/stats/memories_album.dart';
import 'package:music_player/features/stats/memories_note.dart';
import 'package:music_player/features/stats/memories_page_card.dart';
import 'package:music_player/features/stats/memories_photos.dart';
import 'package:music_player/features/stats/memories_view_model.dart';

import '../../core/ui_test_kit.dart';
import 'memories_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  const phone = Size(360, 800);

  Finder pageOf(MemoryPeriod period) =>
      find.byWidgetPredicate((widget) => widget is MemoryPageCard && widget.period == period);

  Future<void> swipe(WidgetTester tester, {bool toOlder = true}) async {
    await tester.flingFrom(
      tester.getTopLeft(find.byType(MemoriesAlbum)) + const Offset(180, 30),
      Offset(toOlder ? -200 : 200, 0),
      1500,
    );
    await tester.pumpAndSettle();
  }

  Future<void> comeBack(WidgetTester tester) async {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
  }

  ScrollPosition album(WidgetTester tester) => tester
      .state<ScrollableState>(
        find.descendant(of: find.byType(MemoriesAlbum), matching: find.byType(Scrollable)),
      )
      .position;

  /// The dots, from the first to the last.
  List<Rect> dots(WidgetTester tester) {
    final found = find.descendant(
      of: find.byType(MemoriesAlbum),
      matching: find.byType(AnimatedContainer),
    );
    return [for (var i = 0; i < found.evaluate().length; i++) tester.getRect(found.at(i))];
  }

  testWidgets('only the pages in sight and one beside them are loaded', (tester) async {
    usePhoneWindow(tester, size: phone);
    final memories = MadeUpMemories(overview: monthsOverview(6));
    await tester.pumpWidget(memories.section());
    await tester.pumpAndSettle();
    expect(memories.open, {monthBack(0), monthBack(1)});
    await swipe(tester);
    expect(tester.getTopLeft(pageOf(monthBack(1))).dx, 16);
    expect(memories.open, {monthBack(0), monthBack(1), monthBack(2)});
    expect(memories.loads, isNot(contains(monthBack(3))));
    await swipe(tester);
    await swipe(tester);
    expect(memories.open, {monthBack(2), monthBack(3), monthBack(4)});
  });

  testWidgets('a single page begins at the margin', (tester) async {
    usePhoneWindow(tester, size: phone);
    await tester.pumpWidget(MadeUpMemories(overview: monthsOverview(1)).section());
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(pageOf(monthBack(0))).dx, 16);
  });

  testWidgets('the last page is reached at the right edge', (tester) async {
    usePhoneWindow(tester, size: phone);
    await tester.pumpWidget(MadeUpMemories(overview: monthsOverview(3)).section());
    await tester.pumpAndSettle();
    for (var i = 0; i < 4; i++) {
      await swipe(tester);
    }
    expect(tester.getTopRight(pageOf(monthBack(2))).dx, 360 - 16);
    expect(dots(tester).last.width, 16);
  });

  testWidgets('a finished song keeps the page, its place and its words', (tester) async {
    usePhoneWindow(tester, size: phone);
    final memories = MadeUpMemories(overview: monthsOverview(6));
    await tester.pumpWidget(memories.section());
    await tester.pumpAndSettle();
    await swipe(tester);
    await swipe(tester);
    final before = album(tester).pixels;
    final container = ProviderScope.containerOf(tester.element(find.byType(MemoriesAlbum)));
    memories.hold = Completer();
    memories.pageOf = (_) => madeUpPage(hours: 10);
    container.invalidate(memoriesOverviewProvider);
    container.invalidate(memoryPageProvider(monthBack(2)));
    await tester.pump();
    await tester.pump();
    final hours = find.descendant(of: pageOf(monthBack(2)), matching: find.text('9 hours'));
    expect(hours, findsOneWidget);
    expect(album(tester).pixels, before);
    memories.hold!.complete();
    await tester.pumpAndSettle();
    expect(hours, findsNothing);
    expect(
      find.descendant(of: pageOf(monthBack(2)), matching: find.text('10 hours')),
      findsOneWidget,
    );
    expect(album(tester).pixels, before);
  });

  testWidgets('back in front after midnight: a new month comes first, the open page stays', (
    tester,
  ) async {
    usePhoneWindow(tester, size: phone);
    final memories = MadeUpMemories(overview: monthsOverview(4));
    await tester.pumpWidget(memories.section());
    await tester.pumpAndSettle();
    expect(find.text('So far · 9 hours'), findsOneWidget);
    await swipe(tester);
    expect(tester.getTopLeft(pageOf(monthBack(1))).dx, 16);
    final loadsBefore = memories.overviewLoads;
    memories.overview = madeUpOverview(
      age: MemoryAge.months,
      periods: [for (var i = -1; i < 4; i++) monthBack(i)],
      today: DateTime(2027),
    );
    await comeBack(tester);
    expect(memories.overviewLoads, loadsBefore + 1);
    expect(tester.getTopLeft(pageOf(monthBack(1))).dx, 16);
    expect(dots(tester).indexWhere((dot) => dot.width == 16), 2);
    await swipe(tester, toOlder: false);
    await swipe(tester, toOlder: false);
    expect(tester.getTopLeft(pageOf(monthBack(-1))).dx, 16);
    expect(
      find.descendant(of: pageOf(monthBack(-1)), matching: find.text('So far · 9 hours')),
      findsOneWidget,
    );
    expect(find.text('So far · 9 hours'), findsOneWidget);
  });

  testWidgets('weeks that become months start at the first page', (tester) async {
    usePhoneWindow(tester, size: phone);
    final memories = MadeUpMemories(
      overview: madeUpOverview(
        age: MemoryAge.underAMonth,
        periods: [for (var i = 0; i < 4; i++) weekBack(i)],
      ),
    );
    await tester.pumpWidget(memories.section());
    await tester.pumpAndSettle();
    expect(find.text('This week'), findsOneWidget);
    expect(find.text('Nov 30 – Dec 6 · 9 hours'), findsOneWidget);
    expect(find.text('Each month gets its own page once it ends.'), findsOneWidget);
    await swipe(tester);
    await swipe(tester);
    memories.overview = monthsOverview(3);
    await comeBack(tester);
    expect(tester.getTopLeft(pageOf(monthBack(0))).dx, 16);
    expect(dots(tester).first.width, 16);
    expect(find.text('Each month gets its own page once it ends.'), findsNothing);
  });

  testWidgets('the open page stays when the screen turns', (tester) async {
    usePhoneWindow(tester, size: phone);
    await tester.pumpWidget(MadeUpMemories(overview: monthsOverview(8)).section());
    await tester.pumpAndSettle();
    await swipe(tester);
    await swipe(tester);
    tester.view.physicalSize = const Size(1600, 720);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(pageOf(monthBack(2))).dx, 16);
    expect(tester.getSize(pageOf(monthBack(2))).width, 400);
    tester.view.physicalSize = phone * 2;
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(pageOf(monthBack(2))).dx, 16);
  });

  testWidgets('the dots of 40 months stay on the screen', (tester) async {
    usePhoneWindow(tester, size: phone);
    await tester.pumpWidget(MadeUpMemories(overview: monthsOverview(40)).section());
    await tester.pumpAndSettle();
    void expectDots({required int current, required bool moreBefore, required bool moreAfter}) {
      final shown = dots(tester);
      expect(shown.first.left, greaterThanOrEqualTo(16));
      expect(shown.last.right, lessThanOrEqualTo(360 - 16));
      expect(shown.where((dot) => dot.width == 16), hasLength(1));
      expect(shown.indexWhere((dot) => dot.width == 16), current);
      if (current != 0) expect(shown.first.width, moreBefore ? 4 : 6);
      if (current != shown.length - 1) expect(shown.last.width, moreAfter ? 4 : 6);
    }

    expect(dots(tester), hasLength(27));
    expectDots(current: 0, moreBefore: false, moreAfter: true);
    album(tester).jumpTo(20 * 320);
    await tester.pumpAndSettle();
    expectDots(current: 13, moreBefore: true, moreAfter: true);
    album(tester).jumpTo(album(tester).maxScrollExtent);
    await tester.pumpAndSettle();
    expectDots(current: 26, moreBefore: true, moreAfter: false);
  });

  testWidgets('without animations the dots change at once', (tester) async {
    usePhoneWindow(tester, size: phone);
    await tester.pumpWidget(
      MadeUpMemories(overview: monthsOverview(4)).section(disableAnimations: true),
    );
    await tester.pumpAndSettle();
    album(tester).jumpTo(320);
    await tester.pump();
    await tester.pump();
    expect([for (final dot in dots(tester)) dot.width], [6, 16, 6, 6]);
  });

  testWidgets('the row does not get lower when its highest page is dropped', (tester) async {
    usePhoneWindow(tester, size: phone);
    final memories = MadeUpMemories(
      overview: monthsOverview(6),
      notes: [
        for (var i = 1; i <= 3; i++)
          madeUpNote(i, 'Made-up $i', 'A made-up note on this song.', DateTime(2026, 12, i)),
      ],
    );
    await tester.pumpWidget(memories.section());
    await tester.pumpAndSettle();
    final height = tester.getSize(find.byType(MemoriesAlbum)).height;
    for (var i = 0; i < 3; i++) {
      await swipe(tester);
    }
    expect(memories.open, isNot(contains(monthBack(0))));
    expect(tester.getSize(find.byType(MemoriesAlbum)).height, height);
  });

  testWidgets('a photo plays the most played songs of its time from the one on it', (tester) async {
    usePhoneWindow(tester);
    final queue = [madeUpSong(3, 'Made-up Harbour', 4), madeUpSong(9, 'Made-up Road', 1)];
    final memories = MadeUpMemories(
      overview: monthsOverview(1),
      yearAgo: (day: DateTime(2025, 12, 6), song: queue.first, queue: queue, note: null),
    );
    await tester.pumpWidget(memories.section());
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TopSongPhoto));
    await tester.tap(find.byType(YearAgoPhoto));
    expect(
      [for (final play in memories.plays) play.songIds],
      [
        [1, 2],
        [3, 9],
      ],
    );
    expect(
      {for (final play in memories.plays) (play.listName, play.startIndex)},
      {('Memories', 0)},
    );
  });

  testWidgets('a tap on a note is told, and without a listener a note is only text', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final note = madeUpNote(5, 'Made-up Window', 'Rain on the window', DateTime(2026, 12, 2));
    final memories = MadeUpMemories(overview: monthsOverview(1), notes: [note]);
    final told = <NoteOnSong>[];
    final label = find.bySemanticsLabel(RegExp('Rain on the window'));
    await tester.pumpWidget(memories.section(onNote: told.add, notes: const Text('below')));
    await tester.pumpAndSettle();
    expect(tester.getSemantics(label), isSemantics(isButton: true, hasTapAction: true));
    await tester.tap(find.byType(MemoryNote));
    expect(told, [note]);
    expect(
      tester.getTopLeft(find.text('below')).dy,
      greaterThan(tester.getBottomLeft(find.byType(MemoriesAlbum)).dy - 1),
    );
    await tester.pumpWidget(memories.section());
    await tester.pumpAndSettle();
    expect(tester.getSemantics(label), isSemantics(isButton: false, hasTapAction: false));
  });

  testWidgets('a song named like a word of the sentence is bold only in its own place', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final memories = MadeUpMemories(
      overview: monthsOverview(1),
      pageOf: (_) => madeUpPage(repeated: madeUpSong(8, 'played', 6)),
    );
    await tester.pumpWidget(memories.section());
    await tester.pumpAndSettle();
    final sentence = find.text('On Sat, Dec 5 you played played 6 times.', findRichText: true);
    final bold = <String>[];
    tester.renderObject<RenderParagraph>(sentence).text.visitChildren((span) {
      if (span is TextSpan && span.style?.fontWeight == FontWeight.w600) bold.add(span.text!);
      return true;
    });
    expect(bold, ['played']);
  });

  testWidgets('what a screen reader says', (tester) async {
    usePhoneWindow(tester);
    final memories = MadeUpMemories(
      overview: monthsOverview(3),
      pageOf: (_) => madeUpPage(firstHeardCount: 8),
    );
    await tester.pumpWidget(memories.section());
    await tester.pumpAndSettle();
    expect(tester.getSemantics(find.text('Memories')), isSemantics(isHeader: true));
    expect(find.bySemanticsLabel('Months, newest first. Swipe for older ones'), findsOneWidget);
    expect(tester.getSemantics(find.text('December 2026')), isSemantics(isHeader: true));
    expect(
      tester.getSemantics(find.bySemanticsLabel('Play Made-up Kites').first),
      isSemantics(isButton: true, hasTapAction: true),
    );
    expect(find.text('+5'), findsWidgets);
    expect(find.bySemanticsLabel('+5'), findsNothing);
  });

  testWidgets('a page that fails to load offers another try', (tester) async {
    usePhoneWindow(tester);
    final memories = MadeUpMemories(
      overview: monthsOverview(1),
      pageOf: (_) => throw StateError('made-up failure'),
    );
    await tester.pumpWidget(memories.section());
    await tester.pumpAndSettle();
    memories.pageOf = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.byType(TopSongPhoto), findsOneWidget);
  });
}
