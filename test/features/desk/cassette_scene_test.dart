import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/desk/desk_scene.dart';
import 'package:music_player/features/desk/scenes/cassette_scene.dart';

import '../../core/ui_test_kit.dart';
import 'desk_scene_test_kit.dart';

T _painter<T extends CustomPainter>(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.byType(CustomPaint))
    .map((paint) => paint.painter)
    .whereType<T>()
    .single;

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
      final tape = _painter<CassetteTapePainter>(tester);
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
    double turn() => _painter<CassetteHubsPainter>(tester).turn.value;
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
}
