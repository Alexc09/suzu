import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/desk/desk_progress_bar.dart';
import 'package:music_player/features/desk/desk_scene.dart';
import 'package:music_player/features/desk/scenes/neon_scene.dart';

import '../../core/ui_test_kit.dart';
import 'desk_scene_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('the grid moves by one line in 2.4 seconds and stays where it is when paused', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final song = DeskTestSong();
    double share() => painterOf<NeonLinesPainter>(tester).share.value;
    await tester.pumpWidget(deskApp(neonScene, song.data()));
    expect(share(), 0);
    await pumpFrames(tester, const Duration(milliseconds: 1200));
    expect(share(), closeTo(0.5, 0.03));

    final stopped = share();
    await tester.pumpWidget(deskApp(neonScene, song.data(isPlaying: false)));
    await pumpFrames(tester, const Duration(seconds: 1));
    expect(share(), stopped);
  });

  testWidgets('one second paints the moving lines 20 times and the progress once', (tester) async {
    usePhoneWindow(tester);
    final song = DeskTestSong();
    await tester.pumpWidget(deskApp(neonScene, song.data()));
    await tester.pump();
    const second = Duration(seconds: 1);
    expect(await countPaints<RenderObject>(tester, second), inInclusiveRange(19, 21));

    song.progress.value = const DeskProgress(Duration(seconds: 50), Duration(seconds: 200));
    expect(await countPaints<RenderCustomPaint>(tester, second), inInclusiveRange(20, 22));
    expect(painterOf<DeskProgressPainter>(tester).progress.value.share, 0.25);
    song.progress.value = const DeskProgress(Duration(seconds: 51), Duration(seconds: 200));
    expect(await countPaints<RenderParagraph>(tester, second), 1, reason: 'only the time');
    await tester.pumpWidget(const SizedBox());
  });
}
