import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/music_map/inside/ground_trees.dart';
import 'package:music_player/features/music_map/inside/playing_mark.dart';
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

  testWidgets('every frame only while something comes in or is dragged, else 25 steps a second', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(insideApp(songs: madeUpSongs(30), taps: Taps(), current: 100));
    expect(await stepsInASecond(tester), greaterThan(100), reason: 'the covers come in');
    await pumpFrames(tester, allIn);
    expect(await stepsInASecond(tester), 25);

    final cover = find.byKey(const ValueKey(107));
    final finger = await tester.startGesture(tester.getCenter(cover));
    await finger.moveBy(const Offset(0, 60));
    expect(await stepsInASecond(tester), greaterThan(100), reason: 'dragged');
    await finger.up();
    await tester.pump(const Duration(milliseconds: 8));
    expect(tester.binding.transientCallbackCount, 1, reason: 'it falls back');
    await pumpFrames(tester, allIn);
    expect(await stepsInASecond(tester), 25);

    await tester.tap(cover);
    expect(await stepsInASecond(tester), 25, reason: 'a tap moves nothing');
  });

  testWidgets('no cover jumps when the clock changes', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(insideApp(songs: madeUpSongs(30), taps: Taps(), current: 100));
    // Past the coming in, which moves fast.
    await pumpFrames(tester, const Duration(milliseconds: 1000));
    var before = shownCovers(tester);
    Future<void> watch(Duration time) async {
      for (var passed = Duration.zero; passed < time; passed += const Duration(milliseconds: 8)) {
        await tester.pump(const Duration(milliseconds: 8));
        final now = shownCovers(tester);
        for (final key in now.keys) {
          expect((now[key]!.center - before[key]!.center).distance, lessThan(0.3));
        }
        before = now;
      }
    }

    await watch(const Duration(seconds: 1));
    expect(tester.binding.transientCallbackCount, 0);
    final finger = await tester.startGesture(tester.getCenter(find.byKey(const ValueKey(107))));
    await watch(const Duration(milliseconds: 200));
    expect(tester.binding.transientCallbackCount, 1);
    await finger.cancel();
    await watch(const Duration(milliseconds: 200));
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('no step while the page is covered or the app is in the back', (tester) async {
    usePhoneWindow(tester);
    addTearDown(() => tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));
    await tester.pumpWidget(insideApp(songs: madeUpSongs(9), taps: Taps()));
    await pumpFrames(tester, allIn);
    final motion = tester.widget<RingedCover>(find.byType(RingedCover).first).motion;
    expect(await stepsInASecond(tester, motion), 25);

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
    expect(await stepsInASecond(tester, motion), 0);
    navigator.pop();
    await tester.pump();
    await tester.pump();
    expect(await stepsInASecond(tester, motion), 25);

    for (final state in [AppLifecycleState.inactive, AppLifecycleState.hidden]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    expect(await stepsInASecond(tester, motion), 0);
    for (final state in [AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    expect(await stepsInASecond(tester, motion), 25);
  });

  testWidgets('the glow is never blurred and looks like the blurred disc', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(insideApp(songs: madeUpSongs(9), taps: Taps(), current: 100));
    await pumpFrames(tester, allIn);
    final glow = find.byWidgetPredicate((w) => w is CustomPaint && w.painter is GlowPainter);
    expect(tester.renderObject(glow), paints..circle(hasMaskFilter: false));
    final motion = tester.widget<RingedCover>(find.byType(RingedCover).first).motion;

    const middle = Offset(100, 100);
    Future<List<int>> alphas(void Function(Canvas canvas) paint) async {
      final recorder = PictureRecorder();
      paint(Canvas(recorder));
      final picture = recorder.endRecording();
      final image = await picture.toImage(200, 200);
      final bytes = (await image.toByteData())!;
      image.dispose();
      picture.dispose();
      return [for (var x = 100; x < 200; x++) bytes.getUint8((100 * 200 + x) * 4 + 3)];
    }

    await tester.runAsync(() async {
      for (final diameter in [48.0, 90.0]) {
        final drawn = await alphas((canvas) {
          canvas.translate(middle.dx - diameter / 2, middle.dy - diameter / 2);
          GlowPainter(
            motion: motion,
            color: const Color(0xFFFFB038),
            isMoving: false,
            isDragged: true,
          ).paint(canvas, Size.square(diameter));
        });
        // Half swollen: 8 dp past the cover, sigma 11, 60%.
        final blurred = await alphas(
          (canvas) => canvas.drawCircle(
            middle,
            diameter / 2 + 8,
            Paint()
              ..color = const Color(0x99FFB038)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 11),
          ),
        );
        final furthest = [
          for (var i = diameter ~/ 2; i < 100; i++) (drawn[i] - blurred[i]).abs(),
        ].reduce(math.max);
        expect(furthest, lessThan(8), reason: 'of 255, outside a cover of $diameter dp');
      }
    });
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

  testWidgets('screen reader: the loaded song says that it is playing, the others do not', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(insideApp(songs: madeUpSongs(5), taps: Taps(), current: 107));
    await pumpFrames(tester, allIn);
    expect(find.semantics.byLabel(RegExp(r'^Play .+, .+\nNow playing$')), findsOne);
    expect(find.semantics.byLabel(RegExp('Now playing')), findsOne);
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
