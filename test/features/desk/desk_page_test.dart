import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/glass/glass.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/features/desk/desk_buttons.dart';
import 'package:music_player/features/desk/desk_page.dart';
import 'package:music_player/features/desk/desk_stage.dart';

import '../../core/ui_test_kit.dart';
import 'desk_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  group('buttons', () {
    testWidgets('go after 5 s without a press, and a tap on the scene brings them back', (
      tester,
    ) async {
      final kit = DeskKit(tester);
      await kit.open();
      expect(kit.areButtonsShown, isTrue);
      await tester.pump(const Duration(seconds: 4));
      expect(kit.areButtonsShown, isTrue);
      await tester.pump(const Duration(seconds: 1));
      expect(kit.areButtonsShown, isFalse);

      await kit.tapScene();
      expect(kit.areButtonsShown, isTrue);
      await kit.tapScene();
      expect(kit.areButtonsShown, isFalse, reason: 'a second tap hides them at once');
      await kit.close();
    });

    testWidgets('go after 3 s at night', (tester) async {
      final kit = DeskKit(tester, time: DateTime(2026, 3, 1, 23));
      await kit.open();
      await tester.pump(const Duration(seconds: 2));
      expect(kit.areButtonsShown, isTrue);
      await tester.pump(const Duration(seconds: 1));
      expect(kit.areButtonsShown, isFalse);
      await kit.close();
    });

    testWidgets('every press starts the time again, also one between the buttons', (tester) async {
      final kit = DeskKit(tester);
      await kit.open();
      final betweenButtons = tester.getTopRight(find.byTooltip('Previous')) + const Offset(8, 30);
      for (final press in [
        () => tester.tap(find.byTooltip('Next')),
        () => tester.tapAt(betweenButtons),
        () => tester.tap(find.byTooltip('Night: dark and dim')),
        () => tester.tap(find.byTooltip('Night: dark and dim')),
      ]) {
        await tester.pump(const Duration(milliseconds: 2900));
        await press();
        await tester.pump();
        expect(kit.areButtonsShown, isTrue);
      }
      await tester.pump(const Duration(milliseconds: 4900));
      expect(kit.areButtonsShown, isTrue);
      await tester.pump(const Duration(milliseconds: 200));
      expect(kit.areButtonsShown, isFalse);
      await kit.close();
    });

    testWidgets('hidden, they can be neither tapped nor read', (tester) async {
      final semantics = tester.ensureSemantics();
      final kit = DeskKit(tester);
      await kit.open();
      expect(find.semantics.byLabel('Play'), findsOne);
      final next = tester.getCenter(find.byTooltip('Next'));
      await tester.pump(const Duration(seconds: 5));
      await kit.settle();
      expect(find.semantics.byLabel('Play'), findsNothing);
      expect(find.semantics.byLabel('Close Suzu on your desk'), findsNothing);
      await tester.tapAt(next);
      await tester.pump();
      expect(kit.player.state.currentSongId, kit.ids[0], reason: 'the tap only shows the buttons');
      expect(kit.areButtonsShown, isTrue);
      semantics.dispose();
      await kit.close();
    });

    testWidgets('stay with a screen reader', (tester) async {
      final kit = DeskKit(tester);
      await kit.open(hasScreenReader: true);
      await tester.pump(const Duration(seconds: 30));
      expect(kit.areButtonsShown, isTrue);
      await kit.tapScene();
      expect(kit.areButtonsShown, isTrue);
      await kit.close();
    });

    testWidgets('the screen reader hears what each one is', (tester) async {
      final semantics = tester.ensureSemantics();
      final kit = DeskKit(tester);
      await kit.open(hasScreenReader: true);
      expect(find.bySemanticsLabel('Lamp, Scene 1 of 3'), findsOneWidget);
      expect(
        tester.getSemantics(find.byTooltip('Night: dark and dim')),
        isSemantics(isButton: true, hasToggledState: true, isToggled: false),
      );
      await expectAccessibleTapTargets(tester);
      semantics.dispose();
      await kit.close();
    });

    testWidgets('Play, Pause, Next and Previous reach the player', (tester) async {
      final semantics = tester.ensureSemantics();
      final kit = DeskKit(tester);
      await kit.open();
      await tester.tap(find.bySemanticsLabel('Play'));
      await kit.settle();
      expect(kit.player.state.isPlaying, isTrue);
      expect(kit.data.isPlaying, isTrue);
      await tester.tap(find.bySemanticsLabel('Pause'));
      await kit.settle();
      expect(kit.player.state.isPlaying, isFalse);
      await tester.tap(find.byTooltip('Next'));
      await kit.settle();
      expect(kit.player.state.currentSongId, kit.ids[1]);
      expect(find.text('title Glass River'), findsOneWidget);
      await tester.tap(find.byTooltip('Previous'));
      await kit.settle();
      expect(kit.player.state.currentSongId, kit.ids[0]);
      semantics.dispose();
      await kit.close();
    });

    for (final size in const [Size(360, 640), Size(640, 360), Size(412, 915), Size(915, 412)]) {
      testWidgets('fit $size at 200% text', (tester) async {
        final kit = DeskKit(tester);
        await kit.open(size: size, textScale: largeTextScale);
        expect(tester.takeException(), isNull);
        final window = Offset.zero & size;
        for (final label in ['Close Suzu on your desk', 'Choose a scene', 'Previous', 'Next']) {
          final button = tester.getRect(find.byTooltip(label));
          expect(window.expandToInclude(button), window, reason: label);
        }
        await kit.close();
      });
    }
  });

  group('scenes', () {
    testWidgets('change with a swipe of more than 60 that goes sideways, round at the ends', (
      tester,
    ) async {
      final kit = DeskKit(tester);
      await kit.open();
      expect(kit.sceneName, 'Lamp');
      await kit.swipe(const Offset(-59, 0));
      expect(kit.sceneName, 'Lamp', reason: 'too short');
      await kit.swipe(const Offset(-100, 80));
      expect(kit.sceneName, 'Lamp', reason: 'too slanted');
      await kit.swipe(const Offset(-61, 0));
      expect(kit.sceneName, 'Window');
      await kit.swipe(const Offset(-100, 70));
      expect(kit.sceneName, 'Shelf');
      await kit.swipe(const Offset(-61, 0));
      expect(kit.sceneName, 'Lamp', reason: 'round at the end');
      await kit.swipe(const Offset(61, 0));
      expect(kit.sceneName, 'Shelf', reason: 'round at the start');
      expect((await kit.settings.read())['desk.scene'], 'shelf');
      await kit.close();
    });

    testWidgets('change with the arrow keys; any other key shows the buttons', (tester) async {
      final kit = DeskKit(tester);
      await kit.open();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await kit.settle();
      expect(kit.sceneName, 'Window');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await kit.settle();
      expect(kit.sceneName, 'Shelf');
      await tester.pump(const Duration(seconds: 5));
      expect(kit.areButtonsShown, isFalse);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
      await tester.pump();
      expect(kit.areButtonsShown, isTrue);
      await kit.close();
    });

    testWidgets('the hint lies under the top row, also below a camera hole', (tester) async {
      final hint = find.text('Swipe sideways for another scene');
      Rect pill() => tester.getRect(find.ancestor(of: hint, matching: find.byType(GlassPane)));
      for (final (size, top) in const [(Size(412, 915), 84.0), (Size(915, 412), 72.0)]) {
        final kit = DeskKit(tester);
        await kit.open(size: size);
        expect(pill().top, top);
        expect(pill().center.dx, size.width / 2);

        const hole = 40.0;
        tester.view.padding = FakeViewPadding(top: hole * tester.view.devicePixelRatio);
        addTearDown(tester.view.resetPadding);
        await tester.pump();
        final row = tester.getRect(find.byTooltip('Choose a scene'));
        expect(row.top, greaterThan(hole));
        expect(pill().top, greaterThan(row.bottom));
        tester.view.resetPadding();
        await kit.close();
      }
    });

    testWidgets('a new scene shows the buttons again', (tester) async {
      final kit = DeskKit(tester);
      await kit.open();
      await tester.pump(const Duration(seconds: 5));
      expect(kit.areButtonsShown, isFalse);
      await kit.swipe(const Offset(-100, 0));
      expect(kit.areButtonsShown, isTrue);
      await kit.close();
    });

    testWidgets('the saved one opens; one that this app does not know opens the first', (
      tester,
    ) async {
      final kit = DeskKit(tester, saved: {'desk.scene': 'shelf'});
      await kit.open();
      expect(kit.sceneName, 'Shelf');
      await kit.close();

      final newer = DeskKit(tester, saved: {'desk.scene': 'hologram'});
      await newer.open();
      expect(newer.sceneName, 'Lamp');
      await newer.close();
    });

    testWidgets('the hint shows until the scene was changed once', (tester) async {
      final hint = find.text('Swipe sideways for another scene');
      final kit = DeskKit(tester);
      await kit.open();
      expect(hint, findsOneWidget);
      expect((await kit.settings.read())['desk.hintSeen'], isNull, reason: 'it may be covered');
      await kit.swipe(const Offset(-100, 0));
      expect(hint, findsNothing);
      expect((await kit.settings.read())['desk.hintSeen'], isTrue);
      await kit.close();

      final again = DeskKit(tester, saved: {'desk.hintSeen': true});
      await again.open();
      expect(hint, findsNothing);
      await again.close();
    });
  });

  group('night', () {
    testWidgets('comes at 22:00 while the page is open, and goes at 7:00', (tester) async {
      final kit = DeskKit(tester, time: DateTime(2026, 3, 1, 21, 59, 30));
      await kit.open();
      expect(kit.data.isNight, isFalse);
      expect(find.text('clock 21:59'), findsOneWidget);
      kit.clock.time = DateTime(2026, 3, 1, 22);
      await tester.pump(const Duration(seconds: 30));
      expect(kit.data.isNight, isTrue);
      expect(find.text('clock 22:0'), findsOneWidget);
      kit.clock.time = DateTime(2026, 3, 2, 7);
      await tester.pump(const Duration(minutes: 1));
      expect(kit.data.isNight, isFalse);
      await kit.close();
    });

    testWidgets('the button wins until the hour changes it, and is not saved', (tester) async {
      final kit = DeskKit(tester, time: DateTime(2026, 3, 1, 21, 58));
      await kit.open();
      await tester.tap(find.byTooltip('Night: dark and dim'));
      await tester.pump();
      expect(kit.data.isNight, isTrue);
      await tester.tap(find.byTooltip('Night: dark and dim'));
      await tester.pump();
      expect(kit.data.isNight, isFalse);
      kit.clock.time = DateTime(2026, 3, 1, 22);
      await tester.pump(const Duration(minutes: 1));
      expect(kit.data.isNight, isTrue);
      expect((await kit.settings.read()).keys, isEmpty);
      await kit.close();
    });

    testWidgets('never comes by itself with the switch off', (tester) async {
      final kit = DeskKit(
        tester,
        saved: {'desk.dimAtNight': false},
        time: DateTime(2026, 3, 1, 23),
      );
      await kit.open();
      expect(kit.data.isNight, isFalse);
      await kit.close();
    });

    testWidgets('dims the buttons by their colours, never through a layer', (tester) async {
      final kit = DeskKit(tester, time: DateTime(2026, 3, 1, 12));
      await kit.open();
      Color closeIcon() => tester.widget<Icon>(find.byIcon(AppIcons.close)).color!;
      final byDay = closeIcon();
      final layers = find.descendant(
        of: find.byType(DeskButtons),
        matching: find.byWidgetPredicate((widget) => widget is ColorFiltered || widget is Opacity),
      );
      expect(layers, findsNothing);
      await tester.tap(find.byTooltip('Night: dark and dim'));
      await tester.pump();
      expect(closeIcon().r, closeTo(byDay.r * 0.62, 0.001));
      expect(closeIcon().a, 1);
      expect(layers, findsNothing);
      await kit.close();
    });

    testWidgets('the scene keeps its state when the night comes', (tester) async {
      final kit = DeskKit(tester);
      await kit.open();
      final before = tester.state(find.byType(MadeUpScene));
      await tester.tap(find.byTooltip('Night: dark and dim'));
      await tester.pump();
      expect(tester.state(find.byType(MadeUpScene)), same(before));
      await kit.close();
    });
  });

  group('leaving', () {
    Future<void> expectLeft(WidgetTester tester, Future<void> Function() leave) async {
      final kit = DeskKit(tester);
      await kit.open();
      expect((kit.bars.areHidden, kit.screen.keepsOn), (true, true), reason: 'also while paused');
      await leave();
      await kit.settle();
      expect(kit.isPageOpen, isFalse);
      expect((kit.bars.areHidden, kit.screen.keepsOn), (false, false));
      await kit.close();
    }

    testWidgets('by Close gives back the bars and the screen', (tester) async {
      await expectLeft(tester, () => tester.tap(find.byTooltip('Close Suzu on your desk')));
    });

    testWidgets('by Back gives back the bars and the screen', (tester) async {
      await expectLeft(tester, tester.binding.handlePopRoute);
    });

    testWidgets('by Esc gives back the bars and the screen', (tester) async {
      await expectLeft(tester, () => tester.sendKeyEvent(LogicalKeyboardKey.escape));
    });

    testWidgets('another full page over it has them until it closes', (tester) async {
      final kit = DeskKit(tester);
      await kit.open();
      kit.navigator.currentState!.push(
        MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('above'))),
      );
      await kit.settle();
      expect((kit.bars.areHidden, kit.screen.keepsOn), (false, false));
      kit.navigator.currentState!.pop();
      await kit.settle();
      expect((kit.bars.areHidden, kit.screen.keepsOn), (true, true));
      expect(kit.areButtonsShown, isTrue);
      await kit.close();
    });
  });

  group('the song', () {
    testWidgets('changes while the page is open', (tester) async {
      final kit = DeskKit(tester);
      await kit.open(isPlaying: true);
      expect(find.text('title Paper Lanterns'), findsOneWidget);
      expect(find.text('artist Made-Up Artist 1'), findsOneWidget);
      expect(find.text('at 0 of 200'), findsOneWidget);
      await kit.player.seekTo(65900);
      await kit.settle();
      expect(find.text('at 65 of 200'), findsOneWidget);
      await kit.player.skipToNext();
      await kit.settle();
      expect(find.text('title Glass River'), findsOneWidget);
      expect(find.text('at 0 of 201'), findsOneWidget);
      await kit.close();
    });

    testWidgets('at the end of the queue is simply paused', (tester) async {
      final kit = DeskKit(tester);
      await kit.open(songCount: 1, isPlaying: true);
      await kit.player.seekTo(200000);
      await kit.player.pause();
      await kit.settle();
      expect(find.text('title Paper Lanterns'), findsOneWidget);
      expect(find.text('at 200 of 200'), findsOneWidget);
      expect(kit.data.isMoving, isFalse);
      await kit.close();
    });

    testWidgets('stays, paused, when the queue is emptied; Close still works', (tester) async {
      final kit = DeskKit(tester);
      await kit.open(isPlaying: true);
      await kit.player.seekTo(30000);
      await kit.settle();
      await kit.player.setQueue(const []);
      await kit.settle();
      expect(find.text('title Paper Lanterns'), findsOneWidget);
      expect(find.text('at 30 of 200'), findsOneWidget);
      expect(kit.data.isPlaying, isFalse);
      await tester.tap(find.byTooltip('Close Suzu on your desk'));
      await kit.settle();
      expect(kit.isPageOpen, isFalse);
      await kit.close();
    });

    testWidgets('may be missing from the start', (tester) async {
      final kit = DeskKit(tester);
      await kit.open(songCount: 0);
      expect(find.text('title '), findsOneWidget);
      expect(tester.takeException(), isNull);
      await kit.close();
    });
  });

  group('nothing runs', () {
    /// How often a frame is asked for in the next [time].
    Future<int> framesWantedIn(WidgetTester tester, Duration time) async {
      var frames = 0;
      const step = Duration(milliseconds: 100);
      for (var passed = Duration.zero; passed < time; passed += step) {
        if (tester.binding.hasScheduledFrame) frames++;
        await tester.pump(step);
      }
      expect(tester.binding.transientCallbackCount, 0);
      return frames;
    }

    testWidgets('while the song is paused', (tester) async {
      final kit = DeskKit(tester);
      await kit.open();
      expect(kit.data.isMoving, isFalse);
      await tester.pump(const Duration(seconds: 5));
      await kit.settle();
      expect(await framesWantedIn(tester, const Duration(seconds: 20)), 0);
      await kit.close();
    });

    testWidgets('the scene moves only while it plays and is in front', (tester) async {
      final kit = DeskKit(tester);
      await kit.open(isPlaying: true);
      expect(kit.data.isMoving, isTrue);

      showDialog<void>(
        context: tester.element(find.byType(DeskPage)),
        builder: (_) => const Text('above'),
      );
      await kit.settle();
      expect(kit.data.isMoving, isFalse, reason: 'under a sheet');
      kit.navigator.currentState!.pop();
      await kit.settle();
      expect(kit.data.isMoving, isTrue);

      for (final state in [AppLifecycleState.inactive, AppLifecycleState.hidden]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump();
      expect(kit.data.isMoving, isFalse, reason: 'behind another app');
      kit.clock.time = DateTime(2026, 3, 1, 23, 5);
      for (final state in [AppLifecycleState.inactive, AppLifecycleState.resumed]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump();
      expect(kit.data.isMoving, isTrue);
      expect(find.text('clock 23:5'), findsOneWidget, reason: 'right at once');
      expect(kit.data.isNight, isTrue);
      await kit.close();
    });

    testWidgets('in the background, not even the position; it is right again in front', (
      tester,
    ) async {
      final kit = DeskKit(tester);
      await kit.open(isPlaying: true);
      final progress = kit.data.progress;
      var changes = 0;
      progress.addListener(() => changes++);
      for (final state in [AppLifecycleState.inactive, AppLifecycleState.hidden]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      // No pump: in the background there are no frames.
      await kit.player.seekTo(40000);
      await tester.binding.delayed(const Duration(seconds: 10));
      expect(changes, 0);
      for (final state in [AppLifecycleState.inactive, AppLifecycleState.resumed]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await kit.settle();
      expect(progress.value.position.inSeconds, greaterThanOrEqualTo(40));
      await kit.close();
    });

    testWidgets('under another page, also when the song goes on', (tester) async {
      final kit = DeskKit(tester);
      await kit.open(isPlaying: true);
      kit.navigator.currentState!.push(
        MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('above'))),
      );
      await kit.settle();
      await tester.pump(const Duration(seconds: 1));
      await kit.player.seekTo(40000);
      await tester.pump();
      expect(await framesWantedIn(tester, const Duration(minutes: 2)), 0);
      kit.navigator.currentState!.pop();
      await kit.settle();
      expect(find.text('at 40 of 200'), findsOneWidget);
      await kit.close();
    });

    testWidgets('with Remove animations: no movement, no drift, no fades', (tester) async {
      double sceneOpacity() => tester
          .widget<FadeTransition>(
            find.ancestor(of: find.byType(DeskStage), matching: find.byType(FadeTransition)).first,
          )
          .opacity
          .value;
      final time = DateTime.fromMillisecondsSinceEpoch(8 * Duration.millisecondsPerMinute);
      final kit = DeskKit(tester, time: time);
      await kit.open(isPlaying: true, disableAnimations: true);
      expect(kit.data.isMoving, isFalse);
      final place = tester.getCenter(find.byType(MadeUpScene));
      expect(place, const Offset(206, 457.5));
      await tester.dragFrom(place, const Offset(-100, 0));
      await tester.pump();
      await tester.pump();
      expect(kit.sceneName, 'Window');
      expect(sceneOpacity(), 1);
      await kit.close();

      final moving = DeskKit(tester, time: time);
      await moving.open(isPlaying: true);
      expect(tester.getCenter(find.byType(MadeUpScene)), const Offset(211, 453.5));
      await tester.dragFrom(place, const Offset(-100, 0));
      await tester.pump();
      await tester.pump();
      expect(moving.sceneName, 'Window');
      expect(sceneOpacity(), lessThan(1), reason: 'here it fades in');
      await moving.settle();
      expect(sceneOpacity(), 1);
      await moving.close();
    });
  });
}
