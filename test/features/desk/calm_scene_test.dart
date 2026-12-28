import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/desk/desk_scene.dart';
import 'package:music_player/features/desk/scenes/calm_scene.dart';

import '../../core/ui_test_kit.dart';
import 'desk_scene_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('the clock and the time follow, also while paused', (tester) async {
    usePhoneWindow(tester);
    final song = DeskTestSong();
    await tester.pumpWidget(deskApp(calmScene, song.data(isPlaying: false)));
    expect(find.text('12:25'), findsOneWidget);
    expect(find.text('1:59 / 5:08'), findsOneWidget);

    song.clock.value = DateTime(2026, 12, 28, 12, 26);
    song.progress.value = const DeskProgress(Duration(minutes: 2), Duration.zero);
    await tester.pump();
    expect(find.text('12:26'), findsOneWidget);
    expect(find.text('2:00'), findsOneWidget, reason: 'the length is not known');
  });

  testWidgets('one second paints the glow 8 times and the rest never', (tester) async {
    usePhoneWindow(tester);
    final song = DeskTestSong();
    await tester.pumpWidget(deskApp(calmScene, song.data()));
    await tester.pump();
    const second = Duration(seconds: 1);
    expect(await countPaints<RenderObject>(tester, second), inInclusiveRange(7, 9));

    song.progress.value = const DeskProgress(Duration(minutes: 2), songLength);
    expect(await countPaints<RenderParagraph>(tester, second), 1, reason: 'only the time');
    await tester.pumpWidget(const SizedBox());
  });
}
