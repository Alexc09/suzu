import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/desk/desk_scene.dart';
import 'package:music_player/features/desk/scenes/radio_scene.dart';

import '../../core/ui_test_kit.dart';
import 'desk_scene_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('the needle goes along the scale with the song and glides over a jump', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final song = DeskTestSong();
    void go(int seconds) => song.progress.value = DeskProgress(
      Duration(seconds: seconds),
      const Duration(seconds: 200),
    );
    double needle() => painterOf<RadioNeedlePainter>(tester).share.value;

    go(50);
    await tester.pumpWidget(deskApp(radioScene, song.data()));
    expect(needle(), 0.25);
    go(51);
    await tester.pump();
    expect(needle(), 0.255);

    go(151);
    await tester.pump();
    await pumpFrames(tester, const Duration(milliseconds: 500));
    expect(needle(), inExclusiveRange(0.3, 0.7));
    await pumpFrames(tester, const Duration(milliseconds: 700));
    expect(needle(), 0.755);
  });

  testWidgets('the dial gets dark when paused, at once with animations removed', (tester) async {
    usePhoneWindow(tester);
    final song = DeskTestSong();
    double light() => painterOf<RadioNeedlePainter>(tester).light.value;

    await tester.pumpWidget(deskApp(radioScene, song.data()));
    expect(light(), 1);
    await tester.pumpWidget(deskApp(radioScene, song.data(isPlaying: false)));
    await pumpFrames(tester, const Duration(milliseconds: 400));
    expect(light(), inExclusiveRange(0, 1));
    await pumpFrames(tester, const Duration(seconds: 1));
    expect(light(), 0);

    Widget still({required bool isPlaying}) => deskApp(
      radioScene,
      song.data(isPlaying: isPlaying, isMoving: false),
      disableAnimations: true,
    );
    await tester.pumpWidget(still(isPlaying: true));
    expect(light(), 1);
    await tester.pumpWidget(still(isPlaying: false));
    expect(light(), 0);
  });

  testWidgets('playing paints the needle once a second and nothing else', (tester) async {
    usePhoneWindow(tester);
    final song = DeskTestSong();
    await tester.pumpWidget(deskApp(radioScene, song.data()));
    await tester.pump();
    const second = Duration(seconds: 1);
    expect(await countPaints<RenderObject>(tester, second), 0, reason: 'the song stands still');

    song.progress.value = const DeskProgress(Duration(minutes: 2), songLength);
    expect(await countPaints<RenderObject>(tester, second), 1);
  });
}
