import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/features/desk/desk_movement.dart';
import 'package:music_player/features/desk/desk_scene.dart';
import 'package:music_player/features/desk/desk_stage.dart';

import '../../core/ui_test_kit.dart';
import 'desk_scene_test_kit.dart';

late double _share;

final _plainScene = DeskScene(
  id: 'plain',
  name: (AppLocalizations l10n) => 'Plain',
  backdrop: (data) => const BoxDecoration(color: Colors.black),
  build: (context, data) => DeskSteps(
    isMoving: data.isMoving,
    period: const Duration(seconds: 10),
    stepsPerSecond: 10,
    builder: (context, share) => ValueListenableBuilder(
      valueListenable: share,
      builder: (context, now, _) {
        _share = now;
        return Text('${MediaQuery.devicePixelRatioOf(context)}');
      },
    ),
  ),
);

void main() {
  final song = DeskTestSong();

  testWidgets('the canvas is scaled into the window, and pictures know the real pixels', (
    tester,
  ) async {
    usePhoneWindow(tester, size: const Size(824, 1900));
    await tester.pumpWidget(deskApp(_plainScene, song.data(isPlaying: false)));
    expect(find.text('4.0'), findsOneWidget); // 2 pixels a dp, drawn twice as large
    expect(tester.getSize(find.byType(DeskSteps)), DeskStage.uprightCanvas);
    expect(tester.getRect(find.byType(DeskSteps)), const Rect.fromLTWH(0, 35, 824, 1830));
  });

  testWidgets('movement stops and goes on where it was, also over night and turning the phone', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(deskApp(_plainScene, song.data()));
    await pumpFrames(tester, const Duration(seconds: 2));
    expect(_share, closeTo(0.2, 0.011));
    final before = _share;

    await tester.pumpWidget(deskApp(_plainScene, song.data(isPlaying: false)));
    await pumpFrames(tester, const Duration(seconds: 2));
    expect(_share, before);

    for (final isNight in [true, false]) {
      await tester.pumpWidget(
        deskApp(_plainScene, song.data(isPlaying: false, isNight: isNight, isUpright: !isNight)),
      );
      expect(find.byType(ColorFiltered), isNight ? findsOneWidget : findsNothing);
      expect(_share, before);
    }

    await tester.pumpWidget(deskApp(_plainScene, song.data()));
    await pumpFrames(tester, const Duration(seconds: 1));
    expect(_share, closeTo(before + 0.1, 0.011));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('drift moves the scene; a small picture is never moved or dimmed', (tester) async {
    usePhoneWindow(tester);
    Widget stage({required bool isSmallPicture}) => themedApp(
      DeskStage(
        scene: _plainScene,
        data: song.data(isPlaying: false, isNight: true),
        drift: const Offset(5, -4),
        isSmallPicture: isSmallPicture,
      ),
    );
    await tester.pumpWidget(stage(isSmallPicture: false));
    expect(tester.getTopLeft(find.byType(DeskSteps)), const Offset(5, -4));
    await tester.pumpWidget(stage(isSmallPicture: true));
    expect(tester.getTopLeft(find.byType(DeskSteps)), Offset.zero);
    expect(find.byType(ColorFiltered), findsNothing);
  });
}
