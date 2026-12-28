import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/features/desk/desk_play_sign.dart';
import 'package:music_player/features/desk/desk_progress_bar.dart';
import 'package:music_player/features/desk/desk_scene.dart';
import 'package:music_player/features/desk/desk_seek_line.dart';
import 'package:music_player/features/desk/desk_touch.dart';
import 'package:music_player/features/desk/scenes/calm_scene.dart';
import 'package:music_player/features/desk/scenes/neon_scene.dart';

import '../../core/ui_test_kit.dart';
import 'desk_scene_test_kit.dart';

/// The parts to touch that Calm and Neon night share.
void main() {
  setUpAll(loadAppFonts);

  final key = find.byType(DeskKey);
  Finder keyWith(IconData icon) => find
      .ancestor(
        of: find.byWidgetPredicate((part) => part is Icon && part.icon == icon),
        matching: key,
      )
      .last;
  double signOpacity(WidgetTester tester) => tester
      .widget<FadeTransition>(
        find.descendant(of: find.byType(DeskPlaySign), matching: find.byType(FadeTransition)),
      )
      .opacity
      .value;

  for (final scene in [calmScene, neonScene]) {
    for (final isUpright in [true, false]) {
      final size = isUpright ? const Size(412, 915) : const Size(915, 412);
      testWidgets('${scene.id} at $size: its keys act, and are 48 or more also at 200% text', (
        tester,
      ) async {
        usePhoneWindow(tester, size: size);
        final log = DeskActionLog();
        for (final textScale in [1.0, largeTextScale]) {
          await tester.pumpWidget(
            deskApp(
              scene,
              DeskTestSong().data(
                title: longJapaneseTitle,
                isMoving: false,
                isUpright: isUpright,
                actions: log.actions,
              ),
              textScale: textScale,
            ),
          );
          for (final icon in [AppIcons.skipPrevious, AppIcons.skipNext]) {
            expect(tester.getSize(keyWith(icon)).shortestSide, greaterThanOrEqualTo(48));
            await tester.tap(keyWith(icon));
          }
          await tester.pump(DeskKey.shortestPress);
          expect(log.calls, ['previous', 'next']);
          log.calls.clear();
          final line = tester.getRect(find.byType(DeskSeekLine));
          expect(line.height, 48);
          for (final other in key.evaluate()) {
            expect(tester.getRect(find.byWidget(other.widget)).overlaps(line), isFalse);
          }
        }
        // The dot stands out over the end of the line.
        await tester.tapAt(
          tester.getRect(find.byType(DeskSeekLine)).centerLeft - const Offset(5, 0),
        );
        expect(log.calls, ['jump 0.00']);
        await tester.pump(const Duration(seconds: 1));
      });
    }

    testWidgets('${scene.id}: the play sign fades in while paused, at once without animations', (
      tester,
    ) async {
      usePhoneWindow(tester);
      final song = DeskTestSong();
      Widget app({required bool isPlaying, bool disableAnimations = false}) => deskApp(
        scene,
        song.data(isPlaying: isPlaying, isMoving: false),
        disableAnimations: disableAnimations,
      );
      await tester.pumpWidget(app(isPlaying: true));
      expect(signOpacity(tester), 0);
      await tester.pumpWidget(app(isPlaying: false));
      await tester.pump(const Duration(milliseconds: 100));
      expect(signOpacity(tester), inExclusiveRange(0, 1));
      await tester.pump(const Duration(milliseconds: 150));
      expect(signOpacity(tester), 1);

      await tester.pumpWidget(app(isPlaying: true, disableAnimations: true));
      await tester.pump();
      expect(signOpacity(tester), 0);
    });

    testWidgets('${scene.id}: the dot grows while a finger drags it', (tester) async {
      usePhoneWindow(tester);
      final song = DeskTestSong();
      await tester.pumpWidget(deskApp(scene, song.data(isPlaying: false)));
      double grown() => painterOf<DeskProgressPainter>(tester).held.value;
      expect(grown(), 0);
      song.progress.value = const DeskProgress(Duration(minutes: 3), songLength, isHeld: true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      expect(grown(), 1);
      song.progress.value = const DeskProgress(Duration(minutes: 3), songLength);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      expect(grown(), 0);
    });
  }
}
