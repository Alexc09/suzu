import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/desk/desk_parts.dart';
import 'package:music_player/features/desk/desk_scene.dart';
import 'package:music_player/features/desk/scenes/record_player_scene.dart';

import '../../core/ui_test_kit.dart';
import 'desk_scene_test_kit.dart';

double _armDegrees(WidgetTester tester) => 360 * _turning(tester, isArm: true).share.value;

DeskTurning _turning(WidgetTester tester, {required bool isArm}) => tester
    .widgetList<DeskTurning>(find.byType(DeskTurning))
    .singleWhere((part) => (part.pivot != null) == isArm);

void main() {
  setUpAll(loadAppFonts);

  double degreesAt(double share) => 13 + 17 * share;

  testWidgets('the arm follows the song, glides over a jump and lies beside when paused', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final song = DeskTestSong();
    void go(int seconds) => song.progress.value = DeskProgress(
      Duration(seconds: seconds),
      const Duration(seconds: 200),
    );
    go(100);
    await tester.pumpWidget(deskApp(recordPlayerScene, song.data()));
    expect(_armDegrees(tester), closeTo(degreesAt(0.5), 0.01));

    go(101);
    await tester.pump();
    expect(_armDegrees(tester), closeTo(degreesAt(0.505), 0.01));

    go(200);
    await tester.pump();
    expect(_armDegrees(tester), lessThan(degreesAt(0.6)));
    await pumpFrames(tester, const Duration(milliseconds: 1300));
    expect(_armDegrees(tester), closeTo(degreesAt(1), 0.01));

    await tester.pumpWidget(deskApp(recordPlayerScene, song.data(isPlaying: false)));
    await pumpFrames(tester, const Duration(milliseconds: 300));
    expect(_armDegrees(tester), inExclusiveRange(0, 29));
    await pumpFrames(tester, const Duration(seconds: 1));
    expect(_armDegrees(tester), 0);
  });

  testWidgets('with animations removed the arm jumps', (tester) async {
    usePhoneWindow(tester);
    final song = DeskTestSong();
    Widget app({required bool isPlaying}) => deskApp(
      recordPlayerScene,
      song.data(isPlaying: isPlaying, isMoving: false),
      disableAnimations: true,
    );
    await tester.pumpWidget(app(isPlaying: true));
    expect(_armDegrees(tester), greaterThan(13));
    await tester.pumpWidget(app(isPlaying: false));
    await tester.pump();
    expect(_armDegrees(tester), 0);
  });

  testWidgets('one second paints the turning label 30 times and the rest never', (tester) async {
    usePhoneWindow(tester);
    final song = DeskTestSong();
    await tester.pumpWidget(deskApp(recordPlayerScene, song.data()));
    await tester.pump();
    const second = Duration(seconds: 1);
    final before = _turning(tester, isArm: false).share.value;
    expect(await countPaints<RenderObject>(tester, second), inInclusiveRange(29, 31));
    final turned = (_turning(tester, isArm: false).share.value - before) % 1;
    expect(turned, closeTo(1 / 1.8, 0.02), reason: 'a turn takes 1.8 seconds');

    song.progress.value = const DeskProgress(Duration(minutes: 2), songLength);
    expect(await countPaints<RenderParagraph>(tester, second), 1, reason: 'only the time');
    await tester.pumpWidget(const SizedBox());
  });
}
