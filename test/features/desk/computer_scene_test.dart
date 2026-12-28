import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/desk/desk_scene.dart';
import 'package:music_player/features/desk/desk_touch.dart';
import 'package:music_player/features/desk/scenes/computer_controls.dart';
import 'package:music_player/features/desk/scenes/computer_scene.dart';
import 'package:music_player/features/desk/scenes/computer_screen.dart';
import 'package:music_player/platform/fake_sound_levels_service.dart';

import '../../core/ui_test_kit.dart';
import 'desk_scene_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  const second = Duration(seconds: 1);
  ComputerTitlePainter title(WidgetTester tester) => painterOf<ComputerTitlePainter>(tester);
  List<double> heights(WidgetTester tester) {
    final painter = painterOf<ComputerLevelsPainter>(tester);
    return [for (var bar = 0; bar < 12; bar++) painter.heightOf(bar)];
  }

  testWidgets(
    'the title runs slowly, stays where it is when paused, and starts again with a song',
    (tester) async {
      usePhoneWindow(tester);
      final song = DeskTestSong();
      await tester.pumpWidget(deskApp(computerScene, song.data(title: longJapaneseTitle)));
      expect(title(tester).offset, 0);
      expect(title(tester).lineWidth, greaterThan(328), reason: 'longer than the screen');
      await pumpFrames(tester, second);
      expect(title(tester).offset, closeTo(40, 6));

      final stopped = title(tester).offset;
      await tester.pumpWidget(
        deskApp(computerScene, song.data(title: longJapaneseTitle, isPlaying: false)),
      );
      await pumpFrames(tester, second);
      expect(title(tester).offset, stopped);

      await tester.pumpWidget(deskApp(computerScene, song.data()));
      expect(title(tester).offset, 0);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('with animations removed the title stands still and is cut with …', (tester) async {
    final semantics = tester.ensureSemantics();
    usePhoneWindow(tester);
    await tester.pumpWidget(
      deskApp(
        computerScene,
        DeskTestSong().data(title: longJapaneseTitle, isMoving: false),
        disableAnimations: true,
      ),
    );
    final words = find.textContaining(longJapaneseTitle);
    expect(tester.widget<Text>(words).overflow, TextOverflow.ellipsis);
    final line = tester.renderObject<RenderParagraph>(
      find.descendant(of: words, matching: find.byType(RichText)),
    );
    expect(line.didExceedMaxLines, isTrue);
    expect(find.bySemanticsLabel('$longJapaneseTitle, The Lantern Club'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('the bars go up and down in 3.4 seconds and lie low when paused', (tester) async {
    usePhoneWindow(tester);
    final song = DeskTestSong();
    await tester.pumpWidget(deskApp(computerScene, song.data()));
    // The first bar's full height is 30% of the room.
    expect(heights(tester).first, closeTo(0.3 * 0.25, 1e-9));
    await pumpFrames(tester, const Duration(milliseconds: 1700));
    expect(heights(tester).first, closeTo(0.3, 0.01));
    await pumpFrames(tester, const Duration(milliseconds: 1700));
    expect(heights(tester).first, closeTo(0.3 * 0.25, 0.01));
    expect(painterOf<ComputerLevelsPainter>(tester).peakOf(0), isNull);

    await tester.pumpWidget(deskApp(computerScene, song.data(isPlaying: false)));
    expect(heights(tester), everyElement(0.04));
  });

  testWidgets('with animations removed the bars are a flat low row', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      deskApp(computerScene, DeskTestSong().data(isMoving: false), disableAnimations: true),
    );
    expect(heights(tester), everyElement(0.08));
  });

  group('with the levels of the sound', () {
    double? lastPeak(WidgetTester tester) => painterOf<ComputerLevelsPainter>(tester).peakOf(11);

    final rising = [for (var band = 0; band < 12; band++) (band + 1) / 12];
    final silence = List.filled(12, 0.0);

    testWidgets('a bar rises at once and falls 1.2 of the height a second', (tester) async {
      usePhoneWindow(tester);
      final sound = FakeSoundLevelsService();
      await tester.pumpWidget(deskApp(computerScene, DeskTestSong().data(levels: sound.levels)));
      expect(heights(tester).first, closeTo(0.3 * 0.25, 1e-9), reason: 'by itself at first');
      sound.send(rising);
      expect(heights(tester), rising);
      for (var i = 0; i < 10; i++) {
        sound.send(silence);
      }
      expect(heights(tester).last, closeTo(1 - 1.2 / 2, 1e-9), reason: 'half a second');
      for (var i = 0; i < 10; i++) {
        sound.send(silence);
      }
      expect(heights(tester), everyElement(0.04));
      sound.send(rising);
      expect(heights(tester), rising);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a line stays at the peak for 0.6 seconds, then falls 0.5 a second to the bar', (
      tester,
    ) async {
      usePhoneWindow(tester);
      final sound = FakeSoundLevelsService();
      await tester.pumpWidget(deskApp(computerScene, DeskTestSong().data(levels: sound.levels)));
      sound.send(List.filled(12, 0.9));
      final soft = List.filled(12, 0.5);
      for (var i = 0; i < 12; i++) {
        sound.send(soft);
      }
      expect(lastPeak(tester), 0.9);
      for (var i = 0; i < 10; i++) {
        sound.send(soft);
      }
      expect(lastPeak(tester), closeTo(0.9 - 0.25, 1e-9));
      for (var i = 0; i < 10; i++) {
        sound.send(soft);
      }
      expect(lastPeak(tester), 0.5);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('paused the lines go, the bars sink as slowly, and then nothing runs', (
      tester,
    ) async {
      usePhoneWindow(tester);
      final song = DeskTestSong();
      final sound = FakeSoundLevelsService();
      await tester.pumpWidget(deskApp(computerScene, song.data(levels: sound.levels)));
      sound.send(List.filled(12, 1));
      await tester.pumpWidget(
        deskApp(computerScene, song.data(isPlaying: false, levels: sound.levels)),
      );
      expect(lastPeak(tester), isNull);
      expect(heights(tester), everyElement(1));
      await tester.pump(const Duration(milliseconds: 500));
      expect(heights(tester).last, closeTo(1 - 1.2 / 2, 1e-9));
      await tester.pump(const Duration(milliseconds: 400));
      expect(heights(tester), everyElement(0.04));
      // The test fails at its end when a timer is left.
    });

    testWidgets('only a scene that moves listens, and a new song does not stop it', (tester) async {
      usePhoneWindow(tester);
      final song = DeskTestSong();
      final sound = FakeSoundLevelsService();
      Future<void> show({String title = 'One', bool isPlaying = true, bool? isMoving}) =>
          tester.pumpWidget(
            deskApp(
              computerScene,
              song.data(
                title: title,
                isPlaying: isPlaying,
                isMoving: isMoving,
                levels: sound.levels,
              ),
            ),
          );
      await show(isMoving: false);
      expect(sound.isWatched, isFalse);
      await show();
      expect(sound.isWatched, isTrue);
      sound.send(rising);
      await show(title: 'Two');
      expect(sound.isWatched, isTrue);
      expect(heights(tester), rising);
      await show(isPlaying: false);
      expect(sound.isWatched, isFalse);
      await show();
      await tester.pumpWidget(const SizedBox());
      expect(sound.isWatched, isFalse);
    });

    testWidgets('new levels paint only the bars', (tester) async {
      usePhoneWindow(tester);
      final sound = FakeSoundLevelsService();
      await tester.pumpWidget(deskApp(computerScene, DeskTestSong().data(levels: sound.levels)));
      await tester.pump();
      sound.send(rising);
      expect(await countPaints<RenderCustomPaint>(tester, const Duration(milliseconds: 20)), 1);
      sound.send(silence);
      expect(await countPaints<RenderParagraph>(tester, const Duration(milliseconds: 20)), 0);
      await tester.pumpWidget(const SizedBox());
    });
  });

  testWidgets('the window shows time, state and progress, the bar below it the clock', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final song = DeskTestSong();
    await tester.pumpWidget(deskApp(computerScene, song.data(isMoving: false)));
    expect(find.text('1:59'), findsOneWidget);
    expect(find.text('Playing'), findsOneWidget);
    expect(find.text('12:25'), findsOneWidget);

    song.progress.value = const DeskProgress(Duration(seconds: 50), Duration(seconds: 200));
    song.clock.value = DateTime(2026, 12, 28, 15, 5);
    await tester.pumpWidget(deskApp(computerScene, song.data(isPlaying: false), is24Hour: false));
    expect(find.text('0:50'), findsOneWidget);
    expect(find.text('Paused'), findsOneWidget);
    expect(find.textContaining(RegExp(r'3:05\sPM')), findsOneWidget);
    expect(painterOf<ComputerSeekPainter>(tester).progress.value.share, 0.25);
  });

  testWidgets('one second paints title and bars 20 times, the time and the progress once', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final song = DeskTestSong();
    await tester.pumpWidget(deskApp(computerScene, song.data()));
    await tester.pump();
    expect(await countPaints<RenderCustomPaint>(tester, second), inInclusiveRange(38, 42));

    song.progress.value = const DeskProgress(Duration(minutes: 2), songLength);
    expect(await countPaints<RenderCustomPaint>(tester, second), inInclusiveRange(39, 43));
    song.progress.value = const DeskProgress(Duration(minutes: 2, seconds: 1), songLength);
    expect(await countPaints<RenderParagraph>(tester, second), 1, reason: 'only the time');
    await tester.pumpWidget(const SizedBox());
  });

  group('to touch', () {
    late DeskTestSong song;
    late DeskActionLog log;
    setUp(() {
      song = DeskTestSong();
      song.progress.value = const DeskProgress(Duration(seconds: 50), Duration(seconds: 200));
      log = DeskActionLog();
    });

    Future<void> show(
      WidgetTester tester, {
      bool isUpright = true,
      bool isPlaying = true,
      double textScale = 1,
    }) async {
      usePhoneWindow(tester, size: isUpright ? const Size(412, 915) : const Size(915, 412));
      final data = song.data(
        actions: log.actions,
        isPlaying: isPlaying,
        isMoving: false,
        isUpright: isUpright,
      );
      await tester.pumpWidget(deskApp(computerScene, data, textScale: textScale));
    }

    Finder keyOf(String label) =>
        find.byWidgetPredicate((widget) => widget is DeskKey && widget.label == label);
    final cross = find.byType(DeskKey).first;
    final suzu = find.byType(DeskKey).last;
    final bar = find.byType(ComputerSeekBar);

    Future<List<String>> press(WidgetTester tester, Finder key) async {
      log.calls.clear();
      await tester.tap(key);
      await tester.pump(DeskKey.shortestPress);
      return [...log.calls];
    }

    testWidgets('every key does what it shows; Play while playing and Pause while paused nothing', (
      tester,
    ) async {
      for (final isUpright in [true, false]) {
        await show(tester, isUpright: isUpright);
        expect(await press(tester, keyOf('Previous')), ['previous']);
        expect(await press(tester, keyOf('Play')), isEmpty);
        expect(await press(tester, keyOf('Pause')), ['playPause']);
        expect(await press(tester, keyOf('Next')), ['next']);
        expect(await press(tester, cross), ['close']);
        expect(await press(tester, suzu), ['openScenes']);
        await show(tester, isUpright: isUpright, isPlaying: false);
        expect(await press(tester, keyOf('Play')), ['playPause']);
        expect(await press(tester, keyOf('Pause')), isEmpty);
      }
    });

    testWidgets('the parts have the sizes of the design, and the X takes touches on 48 x 48', (
      tester,
    ) async {
      await show(tester);
      expect(tester.getRect(cross), const Rect.fromLTWH(350, 125, 34, 30));
      expect(tester.getSize(keyOf('Play')), const Size(83.5, 48));
      expect(tester.getSize(suzu).height, 48);
      expect(tester.getSize(bar), const Size(352, 24));
      await tester.tapAt(tester.getCenter(cross) + const Offset(-23, 23));
      await tester.pump(DeskKey.shortestPress);
      expect(log.calls, ['close']);
    });

    testWidgets('the bars have at least 64 dp, upright and sideways', (tester) async {
      final levels = find.byWidgetPredicate(
        (widget) => widget is CustomPaint && widget.painter is ComputerLevelsPainter,
      );
      for (final isUpright in [true, false]) {
        await show(tester, isUpright: isUpright);
        expect(tester.getSize(levels).height, greaterThanOrEqualTo(64));
      }
    });

    testWidgets('the window ends above the task bar, with large text too', (tester) async {
      for (final isUpright in [true, false]) {
        for (final textScale in [1.0, largeTextScale, 3.0]) {
          await show(tester, isUpright: isUpright, textScale: textScale);
          final keys = tester.getRect(find.byType(ComputerKeys));
          expect(keys.bottom + 10, lessThan((isUpright ? 915 : 412) - 60), reason: '$textScale');
        }
      }
    });

    testWidgets('the seek bar jumps to a tap, and the middle of its thumb is under the finger', (
      tester,
    ) async {
      await show(tester);
      final box = tester.getRect(bar);
      await tester.tapAt(box.center);
      await tester.tapAt(box.topCenter - const Offset(0, 11));
      await tester.tapAt(box.centerLeft + const Offset(9, 0));
      await tester.tapAt(box.centerRight - const Offset(1, 0));
      expect(log.calls, ['jump 0.50', 'jump 0.50', 'jump 0.00', 'jump 1.00']);

      final painter = painterOf<ComputerSeekPainter>(tester);
      expect(painter.thumbOn(box.size).center.dx, closeTo(9 + 334 * 0.25, 1e-9));
    });

    testWidgets('the thumb drags, and looks pushed in from the first touch on', (tester) async {
      await show(tester);
      bool isHeld() => painterOf<ComputerSeekPainter>(tester).isHeld.value;
      final finger = await tester.startGesture(tester.getCenter(bar));
      expect(isHeld(), isTrue);
      await finger.moveBy(const Offset(33.4, 0));
      expect(isHeld(), isTrue);
      await finger.up();
      expect(isHeld(), isFalse);
      expect(log.calls, ['begin 0.50', 'move 0.60', 'end']);
    });

    testWidgets('a pressed key is pushed in and springs back', (tester) async {
      await show(tester);
      final bevel = find.descendant(of: keyOf('Next'), matching: find.byType(ComputerBevel));
      bool isRaised() => tester.widget<ComputerBevel>(bevel).isRaised;
      final icon = find.descendant(of: keyOf('Next'), matching: find.byType(Icon));
      final place = tester.getTopLeft(icon);
      final finger = await tester.startGesture(tester.getCenter(keyOf('Next')));
      await tester.pump(DeskKey.shortestPress);
      expect(isRaised(), isFalse);
      expect(tester.getTopLeft(icon) - place, const Offset(1, 1));
      await finger.up();
      await tester.pump();
      expect(isRaised(), isTrue);
    });

    testWidgets('a screen reader gets the keys, the state and one slider, not what the page has', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await show(tester);
      for (final label in ['Previous', 'Play', 'Pause', 'Next', 'Position in song', 'Playing']) {
        expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
      }
      expect(find.bySemanticsLabel(RegExp('Suzu|Close|0:50')), findsNothing);
      semantics.dispose();
    });
  });
}
