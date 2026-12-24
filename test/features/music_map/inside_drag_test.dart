import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/features/music_map/bubbles/bubble_tuning.dart';
import 'package:music_player/features/music_map/inside/inside_motion.dart';
import 'package:music_player/features/music_map/inside/round_button.dart';
import 'package:music_player/features/music_map/layout/song_spots.dart';

import '../../core/ui_test_kit.dart';
import 'inside_kit.dart';

/// Two covers may float this much towards each other.
const _floating = 7.3;
const _more = ValueKey('more');

Finder _cover(int id) => find.byKey(ValueKey(id));

/// Moves in small steps with a frame after each, so there is a speed for a flick.
Future<void> _drag(WidgetTester tester, TestGesture finger, Offset way, {int steps = 12}) async {
  for (var i = 0; i < steps; i++) {
    await finger.moveBy(way / steps.toDouble());
    await tester.pump(const Duration(milliseconds: 16));
  }
}

/// The smallest gap between two covers.
double _leastGap(Map<Object, Rect> covers) {
  final all = covers.values.toList();
  var least = double.infinity;
  for (final (i, a) in all.indexed) {
    for (final b in all.skip(i + 1)) {
      final gap = (a.center - b.center).distance - (a.width + b.width) / 2;
      if (gap < least) least = gap;
    }
  }
  return least;
}

/// How far the cover that moved most went.
double _furthest(Map<Object, Rect> before, Map<Object, Rect> after, {Object? besides}) => [
  for (final key in before.keys)
    if (key != besides) (after[key]!.center - before[key]!.center).distance,
].reduce((a, b) => a > b ? a : b);

RingedCover _look(WidgetTester tester, int id) =>
    tester.widget(find.descendant(of: _cover(id), matching: find.byType(RingedCover)));

void main() {
  testWidgets('a drag moves the cover, makes room and never plays', (tester) async {
    usePhoneWindow(tester);
    final taps = Taps();
    await tester.pumpWidget(insideApp(songs: madeUpSongs(40), taps: taps));
    await pumpFrames(tester, allIn);
    final before = shownCovers(tester);
    final finger = await tester.startGesture(tester.getCenter(_cover(107)));
    final way = tester.getCenter(find.byType(Flow)) - before[107]!.center;
    await _drag(tester, finger, way);
    await pumpFrames(tester, const Duration(milliseconds: 600));
    final during = shownCovers(tester);
    expect((during[107]!.center - before[107]!.center - way).distance, lessThan(_floating));
    expect(during[107]!.width, closeTo(before[107]!.width * 1.08, 0.2));
    expect(_look(tester, 107).isDragged, isTrue);
    expect(_furthest(before, during, besides: 107), greaterThan(20), reason: 'they make room');

    await pumpFrames(tester, const Duration(seconds: 1));
    expect(
      (shownCovers(tester)[107]!.center - during[107]!.center).distance,
      lessThan(0.01),
      reason: 'it does not float under the finger',
    );
    await finger.up();
    await pumpFrames(tester, allIn);
    final after = shownCovers(tester);
    expect(after[107]!.width, closeTo(before[107]!.width, 0.01));
    expect(_look(tester, 107).isDragged, isFalse);
    expect(_furthest(during, after), lessThan(_floating), reason: 'nothing goes back');
    expect(_leastGap(after), greaterThan(8 - _floating));
    expect(taps.songs, isEmpty);
    expect(taps.more, 0);
  });

  testWidgets('under 7 dp it is a tap, however long; from 7 dp on a drag', (tester) async {
    usePhoneWindow(tester);
    final taps = Taps();
    await tester.pumpWidget(insideApp(songs: madeUpSongs(40), taps: taps));
    await pumpFrames(tester, allIn);
    var finger = await tester.startGesture(tester.getCenter(_cover(107)));
    await finger.moveBy(const Offset(6.5, 0));
    await pumpFrames(tester, const Duration(seconds: 1));
    expect(_look(tester, 107).isDragged, isFalse);
    await finger.up();
    expect(taps.songs, [107]);
    finger = await tester.startGesture(tester.getCenter(_cover(107)));
    await finger.moveBy(const Offset(7.5, 0));
    await finger.moveBy(const Offset(-7.5, 0));
    await finger.up();
    await pumpFrames(tester, allIn);
    expect(taps.songs, [107], reason: 'back at the start it is still a drag');
  });

  testWidgets('"and N more" can be dragged too, also by its words', (tester) async {
    usePhoneWindow(tester);
    final taps = Taps();
    await tester.pumpWidget(insideApp(songs: madeUpSongs(40), taps: taps));
    await pumpFrames(tester, allIn);
    for (final grip in [find.byKey(_more), find.textContaining('more')]) {
      final before = tester.getCenter(find.byKey(_more));
      final finger = await tester.startGesture(tester.getCenter(grip));
      await _drag(tester, finger, tester.getCenter(find.byType(Flow)) - before);
      await pumpFrames(tester, const Duration(milliseconds: 200));
      expect(
        (tester.getCenter(find.byKey(_more)) - tester.getCenter(find.byType(Flow))).distance,
        lessThan(_floating),
      );
      expect(tester.widget<MoreButton>(find.byType(MoreButton)).isDragged, isTrue);
      await _drag(tester, finger, const Offset(60, -60));
      await finger.up();
      await pumpFrames(tester, allIn);
    }
    expect(taps.songs, isEmpty);
    expect(taps.more, 0);
  });

  testWidgets('a second finger is ignored', (tester) async {
    usePhoneWindow(tester);
    final taps = Taps();
    await tester.pumpWidget(insideApp(songs: madeUpSongs(9), taps: taps));
    await pumpFrames(tester, allIn);
    for (final early in [true, false]) {
      final first = await tester.startGesture(tester.getCenter(_cover(100)), pointer: 11);
      if (!early) await _drag(tester, first, const Offset(0, 20));
      await pumpFrames(tester, const Duration(milliseconds: 600));
      final before = shownCovers(tester);
      final second = await tester.startGesture(tester.getCenter(_cover(107)), pointer: 12);
      await _drag(tester, second, const Offset(0, 40));
      expect(_furthest(before, shownCovers(tester)), lessThan(_floating));
      await second.up();
      await _drag(tester, first, const Offset(0, 40));
      expect(_look(tester, 100).isDragged, isTrue, reason: 'the first finger still holds');
      expect((tester.getCenter(_cover(100)) - before[100]!.center).distance, greaterThan(20));
      await first.up();
      await pumpFrames(tester, allIn);
    }
    expect(taps.songs, isEmpty);
  });

  for (final cancelled in [false, true]) {
    testWidgets(cancelled ? 'a cancelled touch: no flick, no tap' : 'a flick slides, then rests', (
      tester,
    ) async {
      usePhoneWindow(tester);
      final taps = Taps();
      // Alone: neighbours at the edge would push it back.
      await tester.pumpWidget(insideApp(songs: madeUpSongs(1), taps: taps));
      await pumpFrames(tester, allIn);
      final finger = await tester.startGesture(tester.getCenter(_cover(100)));
      await _drag(tester, finger, const Offset(-30, 0), steps: 4);
      final released = tester.getCenter(_cover(100));
      cancelled ? await finger.cancel() : await finger.up();
      await pumpFrames(tester, const Duration(milliseconds: 700));
      final went = (tester.getCenter(_cover(100)) - released).distance;
      expect(went, cancelled ? lessThan(_floating) : greaterThan(15));
      final rested = shownCovers(tester);
      await pumpFrames(tester, allIn);
      expect(_furthest(rested, shownCovers(tester)), lessThan(_floating));

      final tapped = await tester.startGesture(tester.getCenter(_cover(100)));
      cancelled ? await tapped.cancel() : await tapped.up();
      expect(taps.songs, cancelled ? isEmpty : [100]);
    });
  }

  testWidgets('Remove animations: they make room at once, no flick, no ticker', (tester) async {
    usePhoneWindow(tester);
    final taps = Taps();
    await tester.pumpWidget(insideApp(songs: madeUpSongs(40), taps: taps, disableAnimations: true));
    final before = shownCovers(tester);
    final finger = await tester.startGesture(tester.getCenter(_cover(107)));
    final way = tester.getCenter(find.byType(Flow)) - before[107]!.center;
    for (var i = 0; i < 12; i++) {
      await finger.moveBy(way / 12);
      expect(tester.binding.transientCallbackCount, 0);
      await tester.pump(const Duration(milliseconds: 16));
    }
    final released = shownCovers(tester);
    expect((released[107]!.center - before[107]!.center - way).distance, lessThan(0.01));
    await finger.up();
    expect(tester.binding.transientCallbackCount, 0);
    await tester.pump();
    final after = shownCovers(tester);
    expect(after[107]!.center, offsetMoreOrLessEquals(released[107]!.center, epsilon: 0.01));
    expect(after[107]!.width, before[107]!.width);
    expect(_leastGap(after), greaterThan(7.99));
    await tester.pump(allIn);
    expect(shownCovers(tester), after);
    expect(tester.hasRunningAnimations, isFalse);
    expect(taps.songs, isEmpty);
    await tester.tap(_cover(107));
    expect(taps.songs, [107]);

    final other = await tester.startGesture(tester.getCenter(_cover(100)));
    await _drag(tester, other, const Offset(0, 60));
    await other.up();
    await tester.pumpWidget(
      insideApp(songs: madeUpSongs(40)..removeAt(1), taps: taps, disableAnimations: true),
    );
    expect(_cover(107), findsNothing, reason: 'the drag is over, so new songs show');
  });

  testWidgets('a new size during a drag starts from the usual layout; letting go does nothing', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final taps = Taps();
    Future<void> show(Size size) => tester.pumpWidget(
      insideApp(songs: madeUpSongs(40), taps: taps, size: size, disableAnimations: true),
    );
    await show(const Size(340, 600));
    final usual = shownCovers(tester);
    await show(const Size(360, 640));
    for (final way in [Offset.zero, const Offset(0, 60)]) {
      final finger = await tester.startGesture(tester.getCenter(_cover(107)));
      if (way != Offset.zero) await _drag(tester, finger, way);
      await show(const Size(340, 600));
      expect(shownCovers(tester), usual);
      expect(_look(tester, 107).isDragged, isFalse);
      await finger.moveBy(const Offset(0, 40));
      final second = await tester.startGesture(tester.getCenter(_cover(114)), pointer: 99);
      await second.moveBy(const Offset(0, 40));
      await second.up();
      await finger.up();
      await tester.pump();
      expect(shownCovers(tester), usual);
      expect(taps.songs, isEmpty);
      await show(const Size(360, 640));
    }
  });

  testWidgets('new songs during a drag move nothing until it has come to rest', (tester) async {
    usePhoneWindow(tester);
    final taps = Taps();
    final songs = madeUpSongs(40);
    final last = songs.last.id;
    Future<void> show({int? current, int? without}) => tester.pumpWidget(
      insideApp(
        songs: [
          for (final s in songs)
            if (s.id != without) s,
        ],
        current: current,
        taps: taps,
      ),
    );
    await show();
    await pumpFrames(tester, allIn);
    final finger = await tester.startGesture(tester.getCenter(_cover(107)));
    await _drag(tester, finger, const Offset(0, 50));
    await pumpFrames(tester, const Duration(milliseconds: 600));
    final before = shownCovers(tester);
    await show(current: last, without: 114);
    await tester.pump(const Duration(milliseconds: 16));
    final during = shownCovers(tester);
    expect(during.keys, before.keys);
    expect(_furthest(before, during), lessThan(0.5));
    expect(_look(tester, 107).isDragged, isTrue);

    await finger.up();
    await pumpFrames(tester, allIn);
    final after = shownCovers(tester);
    expect(after.keys, contains(last));
    expect(after.keys, isNot(contains(114)));
    for (final id in before.keys.where(after.containsKey)) {
      expect((after[id]!.center - before[id]!.center).distance, lessThan(_floating));
    }
    expect(taps.songs, isEmpty);
  });

  testWidgets('a song that leaves its spot under a still finger is not swapped for another', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final taps = Taps();
    final songs = madeUpSongs(40);
    await tester.pumpWidget(insideApp(songs: songs, taps: taps, disableAnimations: true));
    final finger = await tester.startGesture(tester.getCenter(_cover(107)));
    await tester.pumpWidget(
      insideApp(songs: [...songs]..removeAt(1), taps: taps, disableAnimations: true),
    );
    await finger.up();
    expect(taps.songs, [107]);
    await tester.pump();
    expect(_cover(107), findsNothing);
  });

  testWidgets('a drag inside a scrolling page does not scroll it', (tester) async {
    usePhoneWindow(tester);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      insideApp(
        songs: madeUpSongs(9),
        taps: Taps(),
        around: (view) => ListView(
          controller: scroll,
          children: [
            SizedBox(height: 600, child: view),
            const SizedBox(height: 900),
          ],
        ),
      ),
    );
    await pumpFrames(tester, allIn);
    final finger = await tester.startGesture(tester.getCenter(_cover(107)));
    await _drag(tester, finger, const Offset(0, -80));
    await finger.up();
    await pumpFrames(tester, allIn);
    expect(scroll.offset, 0);
    await tester.dragFrom(const Offset(3, 580), const Offset(0, -100));
    await tester.pump();
    expect(scroll.offset, greaterThan(0), reason: 'the ground still scrolls');
  });

  testWidgets('screen readers find the covers where a drag left them', (tester) async {
    usePhoneWindow(tester);
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(insideApp(songs: madeUpSongs(9), taps: Taps()));
    await pumpFrames(tester, allIn);
    Offset told() {
      final node = tester.getSemantics(find.bySemanticsLabel('Play Night Bus 1, The Examples'));
      var place = node.rect;
      for (var n = node; n.parent != null; n = n.parent!) {
        if (n.transform != null) place = MatrixUtils.transformRect(n.transform!, place);
      }
      return place.center / tester.view.devicePixelRatio;
    }

    final finger = await tester.startGesture(tester.getCenter(_cover(107)));
    final before = tester.getCenter(_cover(107));
    await _drag(tester, finger, tester.getCenter(find.byType(Flow)) - before);
    await finger.up();
    await pumpFrames(tester, allIn);
    final now = tester.getCenter(_cover(107));
    expect((now - before).distance, greaterThan(20));
    expect((told() - now).distance, lessThan(_floating));
    handle.dispose();
  });

  testWidgets('the gap is kept from the start; the same numbers again change nothing', (
    tester,
  ) async {
    usePhoneWindow(tester);
    Future<void> show(double gap) => tester.pumpWidget(
      insideApp(
        songs: madeUpSongs(40),
        taps: Taps(),
        disableAnimations: true,
        bubbles: BubbleTuning.from(MusicMapTuning(bubbleGap: gap)),
      ),
    );
    await show(24);
    final before = shownCovers(tester);
    expect(_leastGap(before), greaterThan(23.9));
    expect(before.values.every((r) => r.width >= 48), isTrue);
    final finger = await tester.startGesture(tester.getCenter(_cover(107)));
    await _drag(tester, finger, const Offset(0, 40));
    await finger.up();
    await tester.pump();
    final after = shownCovers(tester);
    expect(_furthest(before, after), greaterThan(10));
    expect(_leastGap(after), greaterThan(23.9));
    await show(24);
    expect(shownCovers(tester), after);
  });

  test('the dragged cover is on top, above the song playing, until it has shrunk back', () {
    var settled = 0;
    final motion = InsideMotion(
      spots: layoutSpots(
        songCount: 9,
        box: const Size(380, 600),
        seed: 1,
        moreLabel: const Size(90, 24),
      ),
      centre: const Offset(200, 300),
      moreLabel: const Size(90, 24),
      seed: 1,
      reduceMotion: false,
      enters: false,
      onSettled: () => settled++,
    );
    addTearDown(motion.dispose);
    expect(motion.stack(current: 4).last, 4);
    final from = motion.positionOf(2);
    expect(motion.grab(from, current: 4), isTrue);
    expect(motion.stack(current: 4).last, 4, reason: 'it may still be a tap');
    motion.dragTo(from + const Offset(0, 10));
    expect(motion.stack(current: 4).toList().sublist(8), [4, 2]);
    expect(motion.stack(current: 4).toSet().length, motion.count);
    motion.release(cancelled: true);
    expect(motion.stack(current: 4).last, 2);
    for (var i = 0; i < 90; i++) {
      motion.advance(const Duration(milliseconds: 16));
    }
    expect(motion.stack(current: 4).last, 4);
    expect((motion.isBusy, settled), (false, 1));
  });
}
