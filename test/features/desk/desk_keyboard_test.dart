import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/desk/desk_page.dart';
import 'package:music_player/features/desk/desk_scene.dart';
import 'package:music_player/features/desk/desk_stage.dart';

import '../../core/ui_test_kit.dart';
import 'desk_scene_test_kit.dart';
import 'desk_test_kit.dart';

/// Two scenes with one part each that takes the keyboard focus, and takes the arrows like a line.
class _FocusScenes {
  final part = FocusNode();
  final List<LogicalKeyboardKey> partKeys = [];

  late final scenes = [
    for (final id in ['one', 'two'])
      DeskScene(
        id: id,
        name: (_) => id,
        backdrop: (_) => const BoxDecoration(color: Colors.black),
        hasOwnControls: true,
        build: (_, _) => Focus(
          focusNode: id == 'one' ? part : null,
          onKeyEvent: (_, event) {
            if (event is KeyDownEvent) partKeys.add(event.logicalKey);
            final isArrow = event.logicalKey == LogicalKeyboardKey.arrowRight;
            return isArrow ? KeyEventResult.handled : KeyEventResult.ignored;
          },
          child: const SizedBox(),
        ),
      ),
  ];
}

void main() {
  setUpAll(loadAppFonts);

  String sceneId(WidgetTester tester) => tester
      .widget<DeskStage>(
        find.descendant(of: find.byType(DeskPage), matching: find.byType(DeskStage)),
      )
      .scene
      .id;

  testWidgets('Space and the media keys play and pause, and leave the buttons as they are', (
    tester,
  ) async {
    final kit = DeskKit(tester);
    await kit.open(scenes: _FocusScenes().scenes);
    await tester.pump(const Duration(seconds: 5));
    expect(kit.areButtonsShown, isFalse);
    Future<bool> playsAfter(LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      await tester.pump();
      return kit.player.state.isPlaying;
    }

    expect(await playsAfter(LogicalKeyboardKey.space), isTrue);
    expect(await playsAfter(LogicalKeyboardKey.space), isFalse);
    expect(await playsAfter(LogicalKeyboardKey.mediaPlayPause), isTrue);
    expect(await playsAfter(LogicalKeyboardKey.mediaPause), isFalse);
    expect(await playsAfter(LogicalKeyboardKey.mediaPlay), isTrue);
    expect(kit.areButtonsShown, isFalse);

    // Held down it acts once.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.space);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(kit.player.state.isPlaying, isFalse);
    await kit.close();
  });

  testWidgets('a part with the focus gets Space and its arrows; without it the scene changes', (
    tester,
  ) async {
    final kit = DeskKit(tester);
    final focus = _FocusScenes();
    addTearDown(focus.part.dispose);
    await kit.open(scenes: focus.scenes);
    focus.part.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await kit.settle();
    expect(focus.partKeys, [LogicalKeyboardKey.space, LogicalKeyboardKey.arrowRight]);
    expect(kit.player.state.isPlaying, isFalse);
    expect(sceneId(tester), 'one');

    focus.part.unfocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await kit.settle();
    expect(sceneId(tester), 'two');
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(kit.player.state.isPlaying, isTrue);
    await kit.player.pause();
    await kit.close();
  });

  testWidgets('a small picture takes no keyboard focus', (tester) async {
    final focus = _FocusScenes();
    addTearDown(focus.part.dispose);
    usePhoneWindow(tester);
    final data = DeskTestSong().data(isPlaying: false);
    for (final isSmallPicture in [false, true]) {
      await tester.pumpWidget(deskApp(focus.scenes.first, data, isSmallPicture: isSmallPicture));
      focus.part.requestFocus();
      await tester.pump();
      expect(focus.part.hasFocus, !isSmallPicture);
    }
  });
}
