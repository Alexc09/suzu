import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/desk/desk_page.dart';
import 'package:music_player/features/now_playing/now_playing_page.dart';

import '../../core/ui_test_kit.dart';
import '../now_playing/chords_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('from the chords to the desk and back the screen stays on all the time', (
    tester,
  ) async {
    final kit = ChordsKit(tester);
    await kit.open(chords: usualChords, isPlaying: true, disableAnimations: false);
    expect(kit.screen.keepsOn, isTrue);

    Future<void> passHalfASecond() async {
      for (var i = 0; i < 25; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 2)));
        await tester.pump(const Duration(milliseconds: 20));
        expect(kit.screen.keepsOn, isTrue);
      }
    }

    unawaited(openDeskPage(tester.element(find.byType(NowPlayingPage))));
    await passHalfASecond();
    expect(find.byType(DeskPage), findsOneWidget);
    await tester.tap(find.byTooltip('Close Suzu on your desk'));
    await passHalfASecond();
    expect(find.byType(DeskPage), findsNothing);
    await kit.close();
  });
}
