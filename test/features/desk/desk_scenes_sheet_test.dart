import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/desk/desk_scenes.dart';
import 'package:music_player/features/desk/desk_scenes_sheet.dart';
import 'package:music_player/features/desk/desk_stage.dart';

import '../../core/ui_test_kit.dart';
import '../../data/settings/full_settings_store.dart';
import 'desk_test_kit.dart';

const _notSaved = 'Couldn’t save. Nothing was changed.';

void main() {
  setUpAll(loadAppFonts);

  Finder picture(String name) =>
      find.descendant(of: find.byType(DeskScenesSheet), matching: find.text(name));

  testWidgets('a tap on a picture closes the sheet, shows that scene and saves it', (tester) async {
    final kit = DeskKit(tester);
    await kit.open(isPlaying: true);
    await tester.pump(const Duration(seconds: 3));
    await kit.openSheet();
    expect(kit.isSheetOpen, isTrue);
    expect(kit.data.isMoving, isFalse);
    expect(find.byTooltip('Next'), findsNothing, reason: 'the controls make room');
    await tester.pump(const Duration(seconds: 10));
    await tester.tap(picture('Shelf'));
    await kit.settle();
    expect(kit.isSheetOpen, isFalse);
    expect(kit.sceneName, 'Shelf');
    expect((await kit.settings.read())['desk.scene'], 'shelf');
    expect(find.text('Swipe sideways for another scene'), findsNothing);
    expect(kit.data.isMoving, isTrue);
    expect(kit.areButtonsShown, isTrue);
    await tester.pump(const Duration(seconds: 5));
    expect(kit.areButtonsShown, isFalse);
    await kit.close();
  });

  testWidgets('arrows do nothing behind it; Esc and Back close only the sheet', (tester) async {
    final kit = DeskKit(tester);
    await kit.open();
    for (final leave in [
      () => tester.sendKeyEvent(LogicalKeyboardKey.escape),
      tester.binding.handlePopRoute,
    ]) {
      await kit.openSheet();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await kit.settle();
      expect(kit.sceneName, 'Lamp');
      await leave();
      await kit.settle();
      expect((kit.isSheetOpen, kit.isPageOpen), (false, true));
      expect((kit.bars.areHidden, kit.screen.keepsOn), (true, true));
    }
    await kit.close();
  });

  testWidgets('Dim at night changes the night at once and is saved', (tester) async {
    final kit = DeskKit(tester, time: DateTime(2026, 3, 1, 23));
    await kit.open();
    expect(kit.data.isNight, isTrue);
    await kit.openSheet();
    expect(find.textContaining('turns dark and dim.'), findsOneWidget);
    await tester.tap(find.text('Dim at night'));
    await kit.settle();
    expect(kit.data.isNight, isFalse);
    expect((await kit.settings.read())['desk.dimAtNight'], isFalse);
    expect(kit.isSheetOpen, isTrue);
    await kit.close();
  });

  testWidgets('on a full phone a tap says so and changes nothing; a swipe says nothing', (
    tester,
  ) async {
    final settings = FullSettingsStore();
    final kit = DeskKit(tester, settings: settings, time: DateTime(2026, 3, 1, 23));
    await kit.open();
    settings.isFull = true;
    await kit.swipe(const Offset(-100, 0));
    expect(kit.sceneName, 'Window');
    expect(find.text(_notSaved), findsNothing);

    await kit.openSheet();
    await tester.tap(find.text('Dim at night'));
    await kit.settle();
    expect(find.text(_notSaved), findsOneWidget);
    expect(kit.data.isNight, isTrue);
    await tester.pump(const Duration(seconds: 5));
    await kit.settle();
    expect(find.text(_notSaved), findsNothing);

    await tester.tap(picture('Shelf'));
    await kit.settle();
    expect(kit.sceneName, 'Window');
    expect(find.text(_notSaved).hitTestable(), findsOneWidget, reason: 'over the desk page');
    await tester.pump(const Duration(seconds: 5));
    await kit.close();
  });

  testWidgets('is dark over a light app, and says which scene is picked', (tester) async {
    final semantics = tester.ensureSemantics();
    final kit = DeskKit(tester, saved: {'desk.scene': 'window'});
    await kit.open();
    await kit.openSheet();
    expect(Theme.of(tester.element(picture('Lamp'))).brightness, Brightness.dark);
    for (final (name, isPicked) in [('Lamp', false), ('Window', true)]) {
      expect(
        tester.getSemantics(picture(name)),
        isSemantics(label: name, isButton: true, isSelected: isPicked, hasTapAction: true),
      );
    }
    await kit.close();
    semantics.dispose();
  });

  testWidgets('nothing runs while it is open', (tester) async {
    final kit = DeskKit(tester);
    await kit.open(isPlaying: true);
    await kit.openSheet();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.transientCallbackCount, 0);
    await kit.close();
  });

  for (final size in const [
    Size(412, 915),
    Size(360, 640),
    Size(915, 412),
    Size(640, 360),
    Size(800, 1280),
  ]) {
    for (final textScale in [1.0, 2.0]) {
      testWidgets('the real scenes fit at $size with text x $textScale', (tester) async {
        final kit = DeskKit(tester);
        await kit.open(size: size, textScale: textScale, scenes: deskScenes);
        await kit.openSheet();
        expect(tester.takeException(), isNull);
        final pictures = find.descendant(
          of: find.byType(DeskScenesSheet),
          matching: find.byType(DeskStage),
        );
        expect(pictures, findsNWidgets(deskScenes.length));
        expect(
          tester.getTopLeft(pictures.at(0)).dy,
          tester.getTopLeft(pictures.at(1)).dy,
          reason: 'side by side',
        );
        await tester.scrollUntilVisible(
          find.textContaining('a charger is best'),
          100,
          scrollable: find
              .descendant(of: find.byType(DeskScenesSheet), matching: find.byType(Scrollable))
              .first,
        );
        expect(tester.takeException(), isNull);
        await kit.close();
      });
    }
  }
}
