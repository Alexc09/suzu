import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/list_scrollbar.dart';
import 'package:music_player/core/widgets/long_sliver_list.dart';

import '../ui_test_kit.dart';

const int _songCount = 10000;
const double _barHeight = 120;
const double _footHeight = 130;
const EdgeInsets _bars = EdgeInsets.only(top: _barHeight, bottom: _footHeight);

/// Rows of one or two lines, as in the app, in no order.
double _heightOf(int index) => Random(index).nextInt(3) == 0 ? 94 : 72;

void main() {
  late ScrollController scroll;
  late Set<int> built;
  late int builds;
  late List<int> tapped;
  late List<int> menus;
  late int swipes;

  setUp(() {
    scroll = ScrollController();
    built = {};
    builds = 0;
    tapped = [];
    menus = [];
    swipes = 0;
  });
  tearDown(() => scroll.dispose());

  Widget row(BuildContext context, int index) {
    built.add(index);
    builds++;
    return GestureDetector(
      onTap: () => tapped.add(index),
      child: SizedBox(
        height: _heightOf(index),
        child: Row(
          children: [
            Expanded(child: Text('Song $index')),
            IconButton(onPressed: () => menus.add(index), icon: const Icon(Icons.more_vert)),
          ],
        ),
      ),
    );
  }

  Widget page({int count = _songCount, bool isPlain = false, bool disableAnimations = false}) =>
      themedApp(
        disableAnimations: disableAnimations,
        GestureDetector(
          onHorizontalDragEnd: (_) => swipes++,
          child: ListScrollbar(
            padding: _bars,
            child: CustomScrollView(
              controller: scroll,
              slivers: [
                const SliverToBoxAdapter(
                  child: SizedBox(height: _barHeight, child: Text('Top')),
                ),
                isPlain
                    ? SliverList.builder(itemCount: count, itemBuilder: row)
                    : LongSliverList.builder(itemCount: count, itemBuilder: row),
                const SliverToBoxAdapter(child: SizedBox(height: _footHeight)),
              ],
            ),
          ),
        ),
      );

  /// Scrolls a little, so the thumb shows; it is then at the top of its way.
  Future<void> showThumb(WidgetTester tester) async {
    await tester.drag(find.byType(CustomScrollView), const Offset(-1, -60));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  Offset thumbAtTop() => Offset(phoneSize.width - 12, _barHeight + 30);

  final strip = find.descendant(
    of: find.byType(ListScrollbar),
    matching: find.byWidgetPredicate((w) => w is CustomPaint && '${w.painter}'.contains('Thumb')),
  );

  Future<TestGesture> takeThumb(WidgetTester tester) async {
    await showThumb(tester);
    final finger = await tester.startGesture(thumbAtTop());
    await tester.pump(const Duration(milliseconds: 200));
    return finger;
  }

  int topRow(WidgetTester tester) => built
      .where((i) => find.text('Song $i').evaluate().isNotEmpty)
      .where((i) => tester.getTopLeft(find.text('Song $i')).dy >= 0)
      .reduce(min);

  testWidgets('dragged to the end, the list ends with its last row, with few rows built', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(page());
    final finger = await takeThumb(tester);
    built.clear();
    for (var i = 0; i < 50; i++) {
      await finger.moveBy(const Offset(0, 16));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pump();
    expect(scroll.offset, scroll.position.maxScrollExtent);
    expect(
      tester.getRect(find.text('Song ${_songCount - 1}')).bottom,
      lessThanOrEqualTo(phoneSize.height - _footHeight),
    );
    expect(built.length, lessThan(2000));
    await finger.up();
    await tester.pumpAndSettle();
    expect(find.text('Song ${_songCount - 1}'), findsOneWidget);
  });

  testWidgets('the middle of the way is the middle of the list, and back up is the first row', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(page());
    final finger = await takeThumb(tester);
    const way = 915 - _barHeight - _footHeight - 8 - 48;
    for (var i = 0; i < 10; i++) {
      await finger.moveBy(const Offset(0, way / 20));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(topRow(tester), closeTo(_songCount / 2, _songCount * 0.03));
    for (var i = 0; i < 12; i++) {
      await finger.moveBy(const Offset(0, -way / 20));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(scroll.offset, 0);
    expect(tester.getTopLeft(find.text('Song 0')).dy, greaterThanOrEqualTo(_barHeight));
    await finger.up();
    await tester.pumpAndSettle();
  });

  testWidgets('scrolled by hand from a place near the start, no row is skipped or jumps', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(page());
    final finger = await takeThumb(tester);
    await finger.moveBy(const Offset(0, 40));
    await tester.pump();
    await finger.moveBy(const Offset(0, -30));
    await tester.pump();
    await finger.up();
    await tester.pumpAndSettle();
    expect(topRow(tester), greaterThan(40));

    const step = 50.0;
    var steps = 0;
    while (scroll.offset > 0 && steps++ < 1000) {
      final before = {
        for (final i in built)
          if (find.text('Song $i').evaluate().isNotEmpty)
            i: tester.getTopLeft(find.text('Song $i')).dy,
      };
      final buildsBefore = built.toSet();
      built.clear();
      final offset = scroll.offset;
      scroll.jumpTo(max(0, offset - step));
      await tester.pump();
      expect(built.length, lessThan(40), reason: 'at $offset');
      built.addAll(buildsBefore);
      for (final MapEntry(key: i, value: y) in before.entries) {
        if (find.text('Song $i').evaluate().isEmpty) continue;
        final moved = tester.getTopLeft(find.text('Song $i')).dy - y;
        expect(moved, inInclusiveRange(-0.01, step + 0.01), reason: 'song $i at $offset');
      }
    }
    expect(scroll.offset, 0);
    expect(tester.getTopLeft(find.text('Top')).dy, 0);
    expect(find.text('Song 0'), findsOneWidget);
  });

  testWidgets('a list that is laid out again while far down does not build all rows above', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(page());
    scroll.jumpTo(300000);
    await tester.pump();
    built.clear();
    await tester.pumpWidget(page(isPlain: true));
    expect(built.length, greaterThan(3000), reason: 'the plain list, to compare');
    built.clear();
    await tester.pumpWidget(page());
    expect(built.length, lessThan(60));
  });

  testWidgets('shows while the list scrolls and fades after; hidden, it takes no touch', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(page());
    expect(strip, paintsNothing);
    await showThumb(tester);
    expect(strip, paints..rrect());
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(strip, paintsNothing);
    final before = scroll.offset;
    await tester.dragFrom(thumbAtTop(), const Offset(0, -100));
    await tester.pump();
    expect(scroll.offset, greaterThan(before), reason: 'the list itself was dragged');
    expect(scroll.offset, lessThan(before + 200));
    await tester.pumpAndSettle();
  });

  testWidgets('with "Remove animations" it is there and gone at once', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(page(disableAnimations: true));
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -60));
    await tester.pump();
    expect(strip, paints..rrect());
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pump();
    expect(strip, paintsNothing);
  });

  testWidgets('a quick tap on the thumb goes to the button under it', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(page());
    await showThumb(tester);
    // Brings a row's button under the thumb.
    final button = find.byType(IconButton).at(1);
    scroll.jumpTo(scroll.offset + (tester.getCenter(button) - thumbAtTop()).dy);
    await tester.pump();
    await tester.tapAt(Offset(tester.getCenter(button).dx, thumbAtTop().dy));
    await tester.pump();
    expect(menus, hasLength(1));
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
  });

  testWidgets('a held thumb does not swipe the page', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(page());
    final finger = await takeThumb(tester);
    await finger.moveBy(const Offset(-200, 100));
    await tester.pump();
    await finger.up();
    await tester.pumpAndSettle();
    expect(swipes, 0);
    expect(tapped, isEmpty);
    expect(scroll.offset, greaterThan(10000));
  });

  testWidgets('a list that fits has no scrollbar', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(page(count: 3));
    await showThumb(tester);
    expect(strip, paintsNothing);
  });

  testWidgets('is no stop of a screen reader', (tester) async {
    final handle = tester.ensureSemantics();
    usePhoneWindow(tester);
    await tester.pumpWidget(page(count: 30));
    int nodes() {
      var count = 0;
      bool visit(node) {
        count++;
        node.visitChildren(visit);
        return true;
      }

      visit(tester.getSemantics(find.byType(CustomScrollView)));
      return count;
    }

    final before = nodes();
    scroll.jumpTo(1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(strip, paints..rrect());
    expect(nodes(), before);
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
    handle.dispose();
  });

  testWidgets(
    'a computer keeps the scrollbar of Flutter',
    (tester) async {
      await tester.pumpWidget(page());
      expect(strip, findsNothing);
    },
    variant: const TargetPlatformVariant({TargetPlatform.macOS, TargetPlatform.windows}),
  );

  // Not a limit on a time: the numbers are printed, and the rows are counted.
  for (final isPlain in [true, false]) {
    testWidgets('10,000 rows from top to end: ${isPlain ? 'plain' : 'long'} list', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(page(isPlain: isPlain));
      final finger = await takeThumb(tester);
      builds = 0;
      var longest = Duration.zero;
      for (var i = 0; i < 60; i++) {
        final clock = Stopwatch()..start();
        await finger.moveBy(const Offset(0, 11));
        await tester.pump(const Duration(milliseconds: 16));
        if (clock.elapsed > longest) longest = clock.elapsed;
      }
      debugPrint(
        '${isPlain ? 'plain' : 'long'} list: $builds rows built, '
        'longest frame ${longest.inMicroseconds / 1000} ms',
      );
      await finger.up();
      await tester.pumpAndSettle();
      expect(builds, isPlain ? greaterThan(9000) : lessThan(2000));
    });
  }
}
