import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/desk/desk_progress_bar.dart';
import 'package:music_player/features/desk/desk_scene.dart';
import 'package:music_player/features/desk/scenes/computer_scene.dart';
import 'package:music_player/features/desk/scenes/computer_screen.dart';
import 'package:music_player/platform/fake_sound_levels_service.dart';

import '../../core/ui_test_kit.dart';
import 'desk_scene_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  const second = Duration(seconds: 1);
  ComputerTitlePainter title(WidgetTester tester) => painterOf<ComputerTitlePainter>(tester);
  List<double> levels(WidgetTester tester) {
    final painter = painterOf<ComputerLevelsPainter>(tester);
    return [for (var bar = 0; bar < 12; bar++) painter.levelOf(bar)];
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
    expect(levels(tester).first, 0.25);
    await pumpFrames(tester, const Duration(milliseconds: 1700));
    expect(levels(tester).first, closeTo(1, 0.03));
    await pumpFrames(tester, const Duration(milliseconds: 1700));
    expect(levels(tester).first, closeTo(0.25, 0.03));

    await tester.pumpWidget(deskApp(computerScene, song.data(isPlaying: false)));
    expect(levels(tester), everyElement(0.1));
  });

  group('with the levels of the sound', () {
    List<double> heights(WidgetTester tester) {
      final painter = painterOf<ComputerLevelsPainter>(tester);
      return [for (var bar = 0; bar < 12; bar++) painter.heightOf(bar)];
    }

    final rising = [for (var band = 0; band < 12; band++) (band + 1) / 12];
    final silence = List.filled(12, 0.0);

    testWidgets('the bars go up at once, down in 0.3 seconds, and lie low when paused', (
      tester,
    ) async {
      usePhoneWindow(tester);
      final song = DeskTestSong();
      final sound = FakeSoundLevelsService();
      await tester.pumpWidget(deskApp(computerScene, song.data(levels: sound.levels)));
      expect(levels(tester).first, 0.25, reason: 'by itself until the first levels are there');
      expect(heights(tester).first, closeTo(0.3 * 0.25, 1e-9));

      sound.send(rising);
      expect(heights(tester), rising);
      sound.send(silence);
      expect(heights(tester).last, closeTo(1 - 1 / 6, 1e-9));
      for (var i = 0; i < 5; i++) {
        sound.send(silence);
      }
      expect(heights(tester), everyElement(inInclusiveRange(0.029, 0.09)), reason: 'the low line');
      sound.send(rising);
      expect(heights(tester), rising);

      await tester.pumpWidget(
        deskApp(computerScene, song.data(isPlaying: false, levels: sound.levels)),
      );
      expect(heights(tester), everyElement(lessThan(0.09)));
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
    expect(painterOf<DeskProgressPainter>(tester).progress.value.share, 0.25);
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
}
