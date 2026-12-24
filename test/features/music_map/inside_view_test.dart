import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/music_map/inside/ground_trees.dart';
import 'package:music_player/features/music_map/inside/round_button.dart';
import 'package:music_player/features/music_map/layout/town_layout.dart' show TownTree;

import '../../core/ui_test_kit.dart';
import 'inside_kit.dart';

const _sizes = [Size(320, 480), Size(360, 640), Size(411, 800), Size(800, 360)];

void main() {
  for (final size in _sizes) {
    testWidgets('every button is at least 48 dp at ${size.width} × ${size.height}', (tester) async {
      usePhoneWindow(tester, size: size);
      final taps = Taps();
      for (final count in [1, 5, 24, 103]) {
        await tester.pumpWidget(
          insideApp(songs: madeUpSongs(count), taps: taps, disableAnimations: true),
        );
        final covers = shownCovers(tester);
        for (final rect in covers.values) {
          expect(rect.width, greaterThanOrEqualTo(48));
          expect((Offset.zero & size).contains(rect.topLeft), isTrue);
          expect((Offset.zero & size).contains(rect.bottomRight), isTrue);
        }
        final songs = covers.length - (covers.containsKey('more') ? 1 : 0);
        expect(find.text('and ${count - songs} more'), songs < count ? findsOne : findsNothing);
        await tester.pumpWidget(const SizedBox());
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('covers come in one after another, then float a little without touching', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(insideApp(songs: madeUpSongs(30), taps: Taps()));
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.byType(RoundButton), findsWidgets);
    await pumpFrames(tester, allIn);
    final before = shownCovers(tester);
    await pumpFrames(tester, allIn);
    final after = shownCovers(tester);
    final moves = [for (final key in before.keys) (after[key]!.center - before[key]!.center)];
    expect(moves.where((m) => m.distance > 0.2), isNotEmpty);
    expect(moves.every((m) => m.distance < 7.5), isTrue);
    expect(moves.toSet().length, greaterThan(5), reason: 'each has its own rhythm');
    final all = after.values.toList();
    for (final (i, a) in all.indexed) {
      for (final b in all.skip(i + 1)) {
        expect((a.center - b.center).distance, greaterThan((a.width + b.width) / 2));
      }
    }
  });

  testWidgets('a tap calls for that song, a tap on "and N more" for the list', (tester) async {
    usePhoneWindow(tester);
    final taps = Taps();
    await tester.pumpWidget(insideApp(songs: madeUpSongs(40), taps: taps));
    await pumpFrames(tester, allIn);
    await tester.tap(find.byKey(const ValueKey(107)));
    expect(taps.songs, [107]);
    await tester.tap(find.byKey(const ValueKey('more')));
    await tester.tap(find.textContaining('more'), warnIfMissed: false);
    expect(taps.more, 2);
    expect(taps.songs, [107]);
    await tester.tapAt(const Offset(2, 700));
    expect((taps.songs.length, taps.more), (1, 2), reason: 'the ground is no button');
  });

  testWidgets('with Remove animations nothing moves and no ticker runs', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      insideApp(songs: madeUpSongs(30), taps: Taps(), current: 100, disableAnimations: true),
    );
    expect(tester.binding.transientCallbackCount, 0);
    final before = shownCovers(tester);
    await tester.pump(allIn);
    expect(shownCovers(tester), before);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('no ticker while the page is covered or the app is in the back', (tester) async {
    usePhoneWindow(tester);
    addTearDown(() => tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));
    await tester.pumpWidget(insideApp(songs: madeUpSongs(9), taps: Taps()));
    await pumpFrames(tester, allIn);
    expect(tester.binding.transientCallbackCount, 1, reason: 'one ticker for all covers');

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(
      PageRouteBuilder<void>(
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (_, _, _) => const Scaffold(),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
    navigator.pop();
    await tester.pump();
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 1);

    for (final state in [AppLifecycleState.inactive, AppLifecycleState.hidden]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    expect(tester.binding.transientCallbackCount, 0);
    for (final state in [AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 1);
  });

  testWidgets('one more play keeps every song on its spot, open or opened again', (tester) async {
    usePhoneWindow(tester);
    Future<Map<Object, Rect>> show(int? onceMore) async {
      await tester.pumpWidget(
        insideApp(
          songs: madeUpSongs(40, onceMore: onceMore),
          taps: Taps(),
          disableAnimations: true,
        ),
      );
      return shownCovers(tester);
    }

    final before = await show(null);
    expect(await show(100 + 5 * 7), before);
    await tester.pumpWidget(const SizedBox());
    expect(await show(100 + 5 * 7), before);
  });

  testWidgets('the song playing gets a spot and its mark; a song that is gone leaves its spot', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final songs = madeUpSongs(40);
    final last = songs.last.id;
    Future<Map<Object, Rect>> show({int? current, int? without}) async {
      await tester.pumpWidget(
        insideApp(
          songs: [
            for (final s in songs)
              if (s.id != without) s,
          ],
          current: current,
          taps: Taps(),
          disableAnimations: true,
        ),
      );
      return shownCovers(tester);
    }

    final before = await show();
    expect(before.containsKey(last), isFalse);
    final playing = await show(current: last);
    expect(playing.containsKey(last), isTrue);
    expect(playing.keys.toSet().difference(before.keys.toSet()), {last});
    expect(
      tester
          .widgetList<RingedCover>(find.byType(RingedCover))
          .where((c) => c.isCurrent)
          .single
          .song
          .id,
      last,
    );

    final without = await show(current: last, without: 107);
    expect(without.containsKey(107), isFalse);
    for (final id in playing.keys.where((id) => id != 107)) {
      expect(without[id], playing[id]);
    }
  });

  testWidgets('songs that join while it is open move no cover', (tester) async {
    usePhoneWindow(tester);
    for (final (few, many) in [(5, 6), (5, 60), (60, 200)]) {
      await tester.pumpWidget(const SizedBox());
      Future<Map<Object, Rect>> show(int count) async {
        await tester.pumpWidget(
          insideApp(songs: madeUpSongs(count), taps: Taps(), disableAnimations: true),
        );
        return shownCovers(tester);
      }

      final before = await show(few);
      expect(await show(many), before, reason: '$few, then $many');
    }
    expect(find.textContaining('more'), findsOneWidget);
  });

  testWidgets('a deleted song leaves no "and 0 more"', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      insideApp(songs: madeUpSongs(60), taps: Taps(), disableAnimations: true),
    );
    final spots = shownCovers(tester).length - 1;
    await tester.pumpWidget(
      insideApp(songs: madeUpSongs(spots), taps: Taps(), disableAnimations: true),
    );
    expect(find.text('and 0 more'), findsNothing);
  });

  test('trees stand on the ground, clear of covers and sign, the same each time', () {
    const ground = Rect.fromLTWH(10, 10, 380, 500);
    const spots = [(centre: Offset(200, 260), diameter: 100.0)];
    const sign = Offset(200, 40);
    List<TownTree> trees(int seed) =>
        groundTrees(ground: ground, spots: spots, sign: sign, seed: seed);
    for (var seed = 0; seed < 30; seed++) {
      expect(trees(seed), isNotEmpty);
      expect(trees(seed), trees(seed));
      for (final (:centre, :radius) in trees(seed)) {
        expect(ground.contains(centre), isTrue);
        expect((centre - spots.single.centre).distance, greaterThanOrEqualTo(68 + radius));
        final toSign = centre - sign;
        expect(toSign.dx.abs() >= 90 || toSign.dy.abs() >= 22, isTrue);
      }
    }
  });

  testWidgets('screen readers and keyboards: a name and a tap for every button', (tester) async {
    usePhoneWindow(tester);
    final handle = tester.ensureSemantics();
    final taps = Taps();
    await tester.pumpWidget(insideApp(songs: madeUpSongs(1240), taps: taps));
    await pumpFrames(tester, allIn);
    final song = find.semantics.byLabel('Play Night Bus 1, The Examples');
    expect(song, findsOne);
    expect(song.evaluate().single.getSemanticsData().flagsCollection.isButton, isTrue);
    tester.semantics.performAction(song, SemanticsAction.tap);
    expect(taps.songs, [107]);
    tester.semantics.performAction(
      find.semantics.byLabel(RegExp(r'^And 1,2\d\d more: show all songs as a list$')),
      SemanticsAction.tap,
    );
    expect(taps.more, 1);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(taps.songs.length, 2);
    handle.dispose();
  });

  testWidgets('dark, with big text', (tester) async {
    usePhoneWindow(tester, size: const Size(360, 640));
    await tester.pumpWidget(
      insideApp(
        songs: madeUpSongs(103),
        taps: Taps(),
        brightness: Brightness.dark,
        textScale: largeTextScale,
        disableAnimations: true,
      ),
    );
    expectTextWhole(tester, find.textContaining('more'));
    expect(tester.takeException(), isNull);
  });
}
