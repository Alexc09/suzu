import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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

/// What makes the scene dark at night.
final _dimming = find.byWidgetPredicate(
  (widget) =>
      widget is DecoratedBox &&
      switch (widget.decoration) {
        BoxDecoration(:final backgroundBlendMode) => backgroundBlendMode == BlendMode.modulate,
        _ => false,
      },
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
      expect(_dimming, isNight ? findsOneWidget : findsNothing);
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
    expect(_dimming, findsNothing);
  });

  testWidgets('night makes the scene dark and a little warm, without a layer over it', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final white = DeskScene(
      id: 'white',
      name: (AppLocalizations l10n) => 'White',
      backdrop: (data) => const BoxDecoration(color: Colors.white),
      build: (context, data) => const SizedBox.expand(),
    );
    await tester.pumpWidget(deskApp(white, song.data(isNight: true)));
    expect(find.byType(ColorFiltered), findsNothing);
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.ancestor(of: find.byType(DeskStage), matching: find.byType(RepaintBoundary)).first,
    );
    final color = await tester.runAsync(() async {
      final image = await boundary.toImage();
      final bytes = (await image.toByteData())!;
      final middle = 4 * (image.height ~/ 2 * image.width + image.width ~/ 2);
      image.dispose();
      return [for (var i = 0; i < 4; i++) bytes.getUint8(middle + i)];
    });
    expect(color, [closeTo(101, 1), closeTo(97, 1), closeTo(90, 1), 255]);
  });
}
