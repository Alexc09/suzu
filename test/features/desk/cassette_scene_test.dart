import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/desk/desk_scene.dart';
import 'package:music_player/features/desk/desk_song_place.dart';
import 'package:music_player/features/desk/desk_touch.dart';
import 'package:music_player/features/desk/scenes/cassette_reels.dart';
import 'package:music_player/features/desk/scenes/cassette_scene.dart';
import 'package:music_player/features/desk/scenes/cassette_winding.dart';
import 'package:music_player/features/desk/desk_actions.dart';
import 'package:music_player/features/desk/desk_metal_key.dart';

import '../../core/ui_test_kit.dart';
import 'desk_scene_test_kit.dart';

String _counter(WidgetTester tester) => tester
    .widgetList<Text>(find.byType(Text))
    .map((text) => text.data!)
    .where((text) => RegExp(r'^\d$').hasMatch(text))
    .join();

void main() {
  setUpAll(loadAppFonts);

  testWidgets('the tape winds from the left reel to the right one with the song', (tester) async {
    usePhoneWindow(tester);
    final song = DeskTestSong();
    void go(int seconds) => song.progress.value = DeskProgress(
      Duration(seconds: seconds),
      const Duration(seconds: 200),
    );
    (double, double) reels() {
      final tape = painterOf<CassetteTapePainter>(tester);
      return (tape.leftDiameter, tape.rightDiameter);
    }

    go(0);
    await tester.pumpWidget(deskApp(cassetteScene, song.data()));
    expect(reels(), (90, 38));

    go(200);
    await tester.pump();
    await pumpFrames(tester, const Duration(milliseconds: 500));
    expect(reels().$1, inExclusiveRange(38, 90), reason: 'a jump in the song glides');
    await pumpFrames(tester, const Duration(milliseconds: 700));
    expect(reels(), (38, 90));

    go(100);
    await pumpFrames(tester, const Duration(milliseconds: 1200));
    expect(reels(), (64, 64));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the counter shows minutes and seconds, the lamp playing or paused', (tester) async {
    usePhoneWindow(tester);
    final song = DeskTestSong();
    await tester.pumpWidget(deskApp(cassetteScene, song.data(isPlaying: false)));
    expect(_counter(tester), '0159');
    expect(find.text('PAUSE'), findsOneWidget);

    song.progress.value = const DeskProgress(Duration(minutes: 101, seconds: 7), Duration.zero);
    await tester.pumpWidget(deskApp(cassetteScene, song.data(isMoving: false)));
    expect(_counter(tester), '0107');
    expect(find.text('PLAY'), findsOneWidget);
  });

  testWidgets('the hubs turn once in 2.6 seconds and stay where they are when paused', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final song = DeskTestSong();
    double turn() => painterOf<CassetteHubsPainter>(tester).turn.value;
    await tester.pumpWidget(deskApp(cassetteScene, song.data()));
    final start = turn();
    await pumpFrames(tester, const Duration(milliseconds: 1300));
    expect((turn() - start) % 1, closeTo(0.5, 0.03));

    final stopped = turn();
    await tester.pumpWidget(deskApp(cassetteScene, song.data(isPlaying: false)));
    await pumpFrames(tester, const Duration(seconds: 1));
    expect(turn(), stopped);
  });

  testWidgets('one second paints the hubs 20 times, the tape and the counter once', (tester) async {
    usePhoneWindow(tester);
    final song = DeskTestSong();
    await tester.pumpWidget(deskApp(cassetteScene, song.data()));
    await tester.pump();
    const second = Duration(seconds: 1);
    expect(await countPaints<RenderObject>(tester, second), inInclusiveRange(19, 21));

    song.progress.value = const DeskProgress(Duration(minutes: 2), songLength);
    expect(await countPaints<RenderCustomPaint>(tester, second), inInclusiveRange(20, 22));
    song.progress.value = const DeskProgress(Duration(minutes: 2, seconds: 1), songLength);
    expect(await countPaints<RenderParagraph>(tester, second), 4, reason: 'only the four wheels');
    await tester.pumpWidget(const SizedBox());
  });

  // On the canvas (tonal-desk.css): four keys of 76 x 56, or of 64 x 56 sideways.
  const uprightKeys = [Offset(80, 692), Offset(164, 692), Offset(248, 692), Offset(332, 692)];
  const sidewaysKeys = [Offset(607, 328), Offset(679, 328), Offset(751, 328), Offset(823, 328)];

  for (final isUpright in [true, false]) {
    final keys = isUpright ? uprightKeys : sidewaysKeys;
    final where = isUpright ? 'upright' : 'sideways';

    Future<DeskActionLog> show(WidgetTester tester, {required bool isPlaying}) async {
      usePhoneWindow(tester, size: isUpright ? const Size(412, 915) : const Size(915, 412));
      final log = DeskActionLog();
      final data = DeskTestSong().data(
        isPlaying: isPlaying,
        isMoving: false,
        isUpright: isUpright,
        actions: log.actions,
      );
      await tester.pumpWidget(deskApp(cassetteScene, data));
      return log;
    }

    testWidgets('$where: Previous and Next skip, Play plays and Pause pauses', (tester) async {
      for (final isPlaying in [true, false]) {
        final log = await show(tester, isPlaying: isPlaying);
        await tester.tapAt(keys[0]);
        await tester.tapAt(keys[3]);
        expect(log.calls, ['previous', 'next']);
        log.calls.clear();
        final (down, up) = isPlaying ? (keys[1], keys[2]) : (keys[2], keys[1]);
        await tester.tapAt(down);
        expect(log.calls, isEmpty, reason: 'it does already what the key says');
        await tester.tapAt(up);
        expect(log.calls, ['playPause']);
        await tester.pump(DeskKey.shortestPress);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('$where: a tap on the tape or on the lamp plays or pauses', (tester) async {
      for (final isPlaying in [true, false]) {
        final log = await show(tester, isPlaying: isPlaying);
        await tester.tapAt(isUpright ? const Offset(206, 480) : const Offset(600, 180));
        await tester.tap(find.text(isPlaying ? 'PLAY' : 'PAUSE'));
        expect(log.calls, ['playPause', 'playPause']);
        await tester.pump(DeskKey.shortestPress);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('$where: the four keys are apart and at least 48 x 48', (tester) async {
      await show(tester, isPlaying: true);
      final places = [
        for (final key in find.byType(DeskMetalKey).evaluate())
          tester.getRect(find.byElementPredicate((element) => element == key)),
      ];
      expect(places, hasLength(4));
      for (final (index, place) in places.indexed) {
        expect(place.center, within(distance: 0.5, from: keys[index]));
        expect(place.shortestSide, greaterThanOrEqualTo(48));
        if (index > 0) expect(place.left - places[index - 1].right, closeTo(8, 0.01));
      }
    });
  }

  testWidgets('Play stays down green while playing, Pause amber while paused', (tester) async {
    usePhoneWindow(tester);
    final song = DeskTestSong();
    List<bool> down() => [
      for (final key in tester.widgetList<DeskMetalKey>(find.byType(DeskMetalKey))) key.isDown,
    ];
    List<Color?> icons() => [
      for (final icon in tester.widgetList<Icon>(find.byType(Icon))) icon.color,
    ];
    await tester.pumpWidget(deskApp(cassetteScene, song.data(isMoving: false)));
    expect(down(), [false, true, false, false]);
    expect(icons()[1]!.g, greaterThan(icons()[1]!.r));
    expect(icons()[2], icons()[0]);
    await tester.pumpWidget(deskApp(cassetteScene, song.data(isPlaying: false)));
    expect(down(), [false, false, true, false]);
    expect(icons()[2]!.r, greaterThan(icons()[2]!.b));
    expect(icons()[1], icons()[0]);
  });

  testWidgets('the screen reader gets each key and the place in the song once', (tester) async {
    final semantics = tester.ensureSemantics();
    usePhoneWindow(tester);
    final log = DeskActionLog();
    await tester.pumpWidget(
      deskApp(cassetteScene, DeskTestSong().data(isMoving: false, actions: log.actions)),
    );
    for (final label in ['Previous', 'Play', 'Pause', 'Next', 'Position in song']) {
      expect(find.semantics.byLabel(label), findsOne, reason: label);
    }
    expect(find.semantics.byLabel('Play').evaluate().single, isSemantics(isToggled: true));
    expect(find.semantics.byLabel('Pause').evaluate().single, isSemantics(isToggled: false));
    tester.semantics.increase(find.semantics.byLabel('Position in song'));
    expect(log.calls.single, startsWith('jump '));
    semantics.dispose();
  });

  group('winding', () {
    late DeskTestSong song;
    late List<Duration> jumps;
    late DeskSongPlace place;
    late DeskActionLog log;
    const length = Duration(seconds: 200);

    setUp(() {
      song = DeskTestSong();
      jumps = [];
      log = DeskActionLog();
      place = DeskSongPlace(jump: (position) async => jumps.add(position));
    });

    /// The deck with the page's own place in the song, which starts [at].
    Future<void> show(
      WidgetTester tester, {
      required Duration at,
      bool isPlaying = false,
      bool disableAnimations = false,
    }) async {
      usePhoneWindow(tester);
      place.follow(1, DeskProgress(at, length));
      final look = song.data(isPlaying: isPlaying, isMoving: false);
      final data = DeskSceneData(
        title: look.title,
        artist: look.artist,
        coverBytes: null,
        hue: look.hue,
        progress: place.progress,
        clock: look.clock,
        isPlaying: isPlaying,
        isNight: false,
        isMoving: false,
        isUpright: true,
        actions: DeskActions(
          next: log.actions.next,
          previous: log.actions.previous,
          beginDrag: place.beginDrag,
          moveDrag: place.moveDrag,
          endDrag: place.endDrag,
          cancelDrag: place.cancelDrag,
        ),
      );
      await tester.pumpWidget(deskApp(cassetteScene, data, disableAnimations: disableAnimations));
    }

    Future<void> close(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(DeskSongPlace.longestJump);
      place.dispose();
    }

    double wound(WidgetTester tester) => painterOf<CassetteHubsPainter>(tester).wound.value;

    for (final (name, key, seconds) in [('on', 3, 108), ('back', 0, 92)]) {
      testWidgets('$name at 8 times the speed; the player jumps once, at the end', (tester) async {
        await show(tester, at: const Duration(seconds: 100));
        final finger = await tester.startGesture(uprightKeys[key]);
        await tester.pump(const Duration(milliseconds: 390));
        expect(place.progress.value.isHeld, isFalse);
        await tester.pump(const Duration(milliseconds: 10));
        await pumpFrames(tester, const Duration(milliseconds: 1010));
        expect(place.progress.value.position.inMilliseconds, closeTo(seconds * 1000, 801));
        expect(wound(tester).abs(), closeTo(1 / 0.35, 0.15), reason: 'a turn takes 0.35 s');
        expect(wound(tester).isNegative, key == 0);
        expect(jumps, isEmpty);

        final reached = place.progress.value.position;
        await finger.up();
        await tester.pump();
        expect(jumps, hasLength(1));
        expect((jumps.single - reached).inMilliseconds.abs(), lessThan(2));
        expect(log.calls, isEmpty, reason: 'letting go does not skip');
        final stopped = wound(tester);
        await pumpFrames(tester, const Duration(milliseconds: 500));
        expect(wound(tester), stopped);
        await close(tester);
      });
    }

    testWidgets('stops at the ends, and never starts the next song', (tester) async {
      for (final (key, start, end) in [
        (0, 2, Duration.zero),
        (3, 197, length - CassetteWinding.endGap),
      ]) {
        await show(tester, at: Duration(seconds: start));
        jumps.clear();
        final finger = await tester.startGesture(uprightKeys[key]);
        await tester.pump(DeskKey.holdDelay);
        await pumpFrames(tester, const Duration(seconds: 1));
        expect(place.progress.value.position, end);
        final stopped = wound(tester);
        await pumpFrames(tester, const Duration(milliseconds: 300));
        expect(wound(tester), stopped);
        await finger.up();
        await tester.pump();
        expect(jumps, [end]);
        expect(log.calls, isEmpty);
        await tester.pump(DeskSongPlace.longestJump);
      }
      await close(tester);
    });

    testWidgets('does nothing at the very end', (tester) async {
      await show(tester, at: length);
      final finger = await tester.startGesture(uprightKeys[3]);
      await tester.pump(DeskKey.holdDelay);
      await pumpFrames(tester, const Duration(milliseconds: 500));
      await finger.up();
      await tester.pump();
      expect(jumps, isEmpty);
      expect(log.calls, isEmpty);
      expect(place.progress.value.position, length);
      await close(tester);
    });

    testWidgets('a finger that slides off the key lets it go', (tester) async {
      await show(tester, at: const Duration(seconds: 100));
      final finger = await tester.startGesture(uprightKeys[3]);
      await tester.pump(DeskKey.holdDelay);
      await finger.moveBy(const Offset(10, 0));
      await pumpFrames(tester, const Duration(milliseconds: 500));
      expect(place.progress.value.isHeld, isTrue, reason: 'it only trembled');
      await finger.moveBy(const Offset(-120, 0));
      await tester.pump();
      expect(jumps, hasLength(1));
      final stopped = wound(tester);
      await pumpFrames(tester, const Duration(milliseconds: 300));
      expect(wound(tester), stopped);
      await finger.up();
      expect(jumps, hasLength(1));
      expect(log.calls, isEmpty);
      await close(tester);
    });

    testWidgets('a touch that the phone takes away leaves the song where it was', (tester) async {
      await show(tester, at: const Duration(seconds: 100));
      final finger = await tester.startGesture(uprightKeys[3]);
      await tester.pump(DeskKey.holdDelay);
      await pumpFrames(tester, const Duration(seconds: 1));
      await finger.cancel();
      await tester.pump(const Duration(seconds: 1));
      expect(jumps, isEmpty);
      expect(place.progress.value, const DeskProgress(Duration(seconds: 100), length));
      await close(tester);
    });

    testWidgets('ends with another song and with another scene', (tester) async {
      await show(tester, at: const Duration(seconds: 100));
      final finger = await tester.startGesture(uprightKeys[3]);
      await tester.pump(DeskKey.holdDelay);
      await pumpFrames(tester, const Duration(milliseconds: 300));
      place.follow(2, const DeskProgress(Duration.zero, length));
      await pumpFrames(tester, const Duration(milliseconds: 300));
      expect(place.progress.value.position, Duration.zero);
      await finger.up();
      expect(jumps, isEmpty);

      place.follow(2, const DeskProgress(Duration(seconds: 50), length));
      final second = await tester.startGesture(uprightKeys[3]);
      await tester.pump(DeskKey.holdDelay);
      await pumpFrames(tester, const Duration(milliseconds: 300));
      await tester.pumpWidget(const SizedBox());
      await second.up();
      expect(place.progress.value.isHeld, isFalse);
      expect(jumps, isEmpty);
      await close(tester);
    });

    testWidgets('with animations removed the song moves and the reels stand', (tester) async {
      await show(tester, at: const Duration(seconds: 100), disableAnimations: true);
      final finger = await tester.startGesture(uprightKeys[3], kind: PointerDeviceKind.touch);
      await tester.pump(DeskKey.holdDelay);
      await pumpFrames(tester, const Duration(milliseconds: 500));
      expect(place.progress.value.position, greaterThan(const Duration(seconds: 102)));
      expect(wound(tester), 0);
      await finger.up();
      await close(tester);
    });
  });
}
