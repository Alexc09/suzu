import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/glass/glass_switch.dart';
import 'package:music_player/core/speed_pitch/value_slider.dart';
import 'package:music_player/core/widgets/sheet_message.dart';
import 'package:music_player/data/playback/speed_pitch_controller.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/data/sound/effects_controller.dart';
import 'package:music_player/features/now_playing/now_playing_head.dart';
import 'package:music_player/features/now_playing/speed_pitch_sheet.dart';
import 'package:music_player/features/sound/effects/effects_bar.dart';
import 'package:music_player/features/sound/effects/effects_sheet.dart';
import 'package:music_player/features/sound/effects/middle_tile.dart';
import 'package:music_player/features/sound/effects/speed_pitch_tiles.dart';
import 'package:music_player/platform/fake_effects_service.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';

/// Speed and Pitch in the sheet "EQ & FX", and the sheet "Speed and pitch" next to it.
void main() {
  late FakeEffectsService effects;
  late FakeSoundService sound;
  late ProviderContainer container;

  setUpAll(loadAppFonts);
  setUp(() {
    effects = FakeEffectsService();
    sound = FakeSoundService();
    container = ProviderContainer(
      overrides: [
        sharedSettingsStoreProvider.overrideWithValue(InMemorySettingsStore()),
        effectsServiceProvider.overrideWithValue(effects),
        soundServiceProvider.overrideWithValue(sound),
        sendSpeedPitchProvider.overrideWithValue((_) async {}),
      ],
    );
  });
  tearDown(() {
    container.dispose();
    effects.dispose();
    sound.dispose();
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  Future<void> show(
    WidgetTester tester,
    Widget sheet, {
    Size size = phoneSize,
    Brightness brightness = Brightness.light,
    double textScale = 1,
  }) async {
    usePhoneWindow(tester, size: size);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: themedApp(
          Scaffold(body: sheet),
          brightness: brightness,
          textScale: textScale,
          disableAnimations: true,
        ),
      ),
    );
    await settle(tester);
  }

  Widget effectsSheet() => EffectsSheet(message: SheetMessage(), isMono: false);

  EffectsController controller() => container.read(effectsProvider.notifier);
  SpeedPitch heard() => container.read(speedPitchProvider);
  SoundSpeedPitch inSound() => container.read(effectsSummaryProvider).speedPitch;

  Finder tile(String name) =>
      find.byWidgetPredicate((widget) => widget is MiddleTile && widget.name == name);
  Finder inTile(String name, String words) =>
      find.descendant(of: tile(name), matching: find.text(words));

  /// Along the tile, in shares of its width, then up.
  Future<void> drag(WidgetTester tester, String name, List<double> shares) async {
    await tester.ensureVisible(tile(name));
    await tester.pump();
    final box = tester.getRect(tile(name));
    Offset at(double share) => Offset(box.left + box.width * share, box.center.dy);
    final gesture = await tester.startGesture(at(shares.first));
    for (final share in shares.skip(1)) {
      await gesture.moveTo(at(share));
      await tester.pump();
    }
    await gesture.up();
    await settle(tester);
  }

  testWidgets('a tap and a drag set the value, and the bar names it', (tester) async {
    await show(tester, effectsSheet());
    expect(inTile('Speed', 'Off'), findsWidgets);
    await tester.ensureVisible(tile('Speed'));
    await tester.pump();
    await tester.tap(tile('Speed'));
    await settle(tester);
    expect(inTile('Speed', '0.85×'), findsWidgets);
    await drag(tester, 'Pitch', [0.5, 0.6, 2 / 3]);
    expect(inTile('Pitch', '+2 st'), findsWidgets);
    expect(
      find.descendant(of: find.byType(EffectsBar), matching: find.text('Speed 0.85×, Pitch +2 st')),
      findsOneWidget,
    );
    await drag(tester, 'Speed', [0.3, 0.6, 0.75]);
    expect(heard().speed, 1.5, reason: 'the right half goes from 1× to 2×');
  });

  testWidgets('the middle catches with one tick, and 1× leaves the sound', (tester) async {
    await show(tester, effectsSheet());
    controller().setSoundSpeed(1.5);
    await settle(tester);
    final ticks = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
      call,
    ) async {
      if (call.method == 'HapticFeedback.vibrate') ticks.add(call.arguments);
      return null;
    });
    await drag(tester, 'Speed', [0.75, 0.65, 0.54, 0.52]);
    expect(ticks, ['HapticFeedbackType.selectionClick']);
    expect((heard().speed, inSound().isNone), (1, true));
    await tester.tap(tile('Speed'));
    await settle(tester);
    expect(heard().speed, 1.5, reason: 'from before the drag');
  });

  testWidgets('a speed of the user\'s own says so, and a tap takes it into the sound', (
    tester,
  ) async {
    await show(tester, effectsSheet());
    controller().setOwnSpeed(0.8);
    await settle(tester);
    expect(inTile('Speed', '0.8×, your own'), findsWidgets);
    final hint = find.descendant(
      of: find.byWidgetPredicate((widget) => widget is Visibility && widget.visible),
      matching: find.text('Set a speed first.'),
    );
    expect(hint, findsOneWidget);
    await tester.ensureVisible(tile('Speed'));
    await tester.pump();
    await tester.tap(tile('Speed'));
    await settle(tester);
    expect(inTile('Speed', '0.8×'), findsWidgets);
    expect(hint, findsNothing);
    expect(inSound().speed, 0.8);
  });

  testWidgets('Pitch follows speed does nothing without a speed, then moves the pitch', (
    tester,
  ) async {
    await show(tester, effectsSheet());
    final row = find.text('Pitch follows speed');
    await tester.ensureVisible(row);
    await tester.pump();
    await tester.tap(row);
    await settle(tester);
    expect(heard(), SpeedPitch.normal);
    controller().setSoundSpeed(0.85);
    await settle(tester);
    await tester.tap(row);
    await settle(tester);
    expect(inTile('Pitch', '−2.8 st'), findsWidgets);
    await tester.tap(
      find.descendant(of: find.byType(SpeedPitchTiles), matching: find.byType(GlassSwitch)),
    );
    await settle(tester);
    expect(inTile('Pitch', 'Off'), findsWidgets);
  });

  testWidgets('keys: steps, big steps, the ends, and Space as a tap', (tester) async {
    await show(tester, effectsSheet());
    Focus.of(
      tester.element(
        find.descendant(of: tile('Speed'), matching: find.byType(RawGestureDetector)).first,
      ),
    ).requestFocus();
    await tester.pump();
    Future<double> press(LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      await settle(tester);
      return heard().speed;
    }

    expect(await press(LogicalKeyboardKey.arrowRight), 1.05);
    expect(await press(LogicalKeyboardKey.pageUp), 1.3);
    expect(await press(LogicalKeyboardKey.arrowDown), 1.25);
    expect(await press(LogicalKeyboardKey.home), 0.5);
    expect(await press(LogicalKeyboardKey.end), 2);
    expect(await press(LogicalKeyboardKey.space), 1);
    expect(await press(LogicalKeyboardKey.enter), 2);
  });

  testWidgets('TalkBack: sliders that say the value, and that the pitch follows', (tester) async {
    final semantics = tester.ensureSemantics();
    await show(tester, effectsSheet(), size: const Size(412, 1600));
    controller().pickSound('slowed');
    await settle(tester);
    final speed = tester.getSemantics(find.bySemanticsLabel('Speed')).getSemanticsData();
    expect((speed.value, speed.increasedValue, speed.decreasedValue), ('0.85×', '0.9×', '0.8×'));
    expect(speed.flagsCollection.isSlider, isTrue);
    expect(speed.hasAction(SemanticsAction.tap), isTrue);
    final pitch = tester.getSemantics(find.bySemanticsLabel('Pitch')).getSemanticsData();
    expect(pitch.value, '−2.8 st, follows the speed');
    semantics.dispose();
  });

  testWidgets('a sound that is only a speed shows both badges in the player', (tester) async {
    await show(tester, const NowPlayingHead());
    expect(find.text('FX'), findsNothing);
    controller().toggleSpeed();
    await settle(tester);
    expect(find.text('FX'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Speed 0.85×')), findsOneWidget);
    expect(find.text('0.85×'), findsOneWidget);
    controller().setOn(isOn: false);
    await settle(tester);
    expect(find.text('FX'), findsNothing);
    expect(find.text('0.85×'), findsNothing);
  });

  group('the sheet "Speed and pitch"', () {
    Future<void> dragSpeed(WidgetTester tester, double by) async {
      final slider = find.byType(Slider).first;
      await tester.drag(slider, Offset(tester.getSize(slider).width * by, 0));
      await settle(tester);
    }

    const standard = 'For this song and the ones after it, until you reset.';

    testWidgets('changes the sound while the sound sets the speed, and says so', (tester) async {
      await show(tester, const SpeedPitchSheet());
      expect(find.text(standard), findsOneWidget);
      controller().setOwnSpeed(0.8);
      controller().pickSound('nightcore');
      await settle(tester);
      expect(
        find.text('“Nightcore” sets this speed. A change here changes your effects.'),
        findsOneWidget,
      );
      await dragSpeed(tester, 1 / 3);
      expect(inSound().speed, heard().speed);
      expect(heard().speed, isNot(1.25));
      expect(find.text('Your effects set this speed. A change here changes them.'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Reset speed'));
      await settle(tester);
      expect((heard().speed, inSound().isNone), (1, true));
      expect(find.text(standard), findsOneWidget);
      controller().clear();
      expect(heard().speed, 0.8, reason: 'Nightcore\'s reverb was still set');
    });

    testWidgets('changes the own speed while the effects are off', (tester) async {
      await show(tester, const SpeedPitchSheet());
      controller()
        ..pickSound('nightcore')
        ..setOn(isOn: false);
      await settle(tester);
      expect(find.text(standard), findsOneWidget);
      await dragSpeed(tester, 1 / 3);
      expect(heard().speed, isNot(1));
      expect(inSound().speed, 1.25);
      expect(container.read(effectsProvider).pickedId, 'nightcore');
    });

    testWidgets('names the pitch, or both', (tester) async {
      await show(tester, const SpeedPitchSheet());
      controller().setSoundPitch(2);
      await settle(tester);
      expect(find.text('Your effects set this pitch. A change here changes them.'), findsOneWidget);
      controller().setSoundSpeed(1.5);
      await settle(tester);
      expect(
        find.text('Your effects set this speed and pitch. A change here changes them.'),
        findsOneWidget,
      );
    });

    testWidgets('always shows the same values as the tiles', (tester) async {
      await show(
        tester,
        Column(
          children: [
            Expanded(child: effectsSheet()),
            const Expanded(child: SpeedPitchSheet()),
          ],
        ),
        size: const Size(412, 1800),
      );
      void expectEqual() {
        final sliders = tester.widgetList<ValueSlider>(find.byType(ValueSlider)).toList();
        final tiles = tester.widgetList<MiddleTile>(find.byType(MiddleTile)).toList();
        for (var i = 0; i < 2; i++) {
          expect(tiles[i].setValue ?? tiles[i].heardValue, sliders[i].value);
        }
      }

      for (final change in <VoidCallback>[
        () => controller().setOwnSpeed(0.8),
        () => controller().pickSound('nightcore'),
        () => controller().setSoundPitch(-2),
        () => controller().setSoundSpeed(1),
        () => controller().clear(),
      ]) {
        change();
        await settle(tester);
        expectEqual();
      }
    });
  });

  group('layout', () {
    for (final (name, size, scale) in [
      ('360 wide', const Size(360, 800), 1.0),
      ('360 wide at 200% text', const Size(360, 800), 2.0),
      ('landscape', const Size(800, 360), 1.0),
      ('landscape at 200% text', const Size(800, 360), 2.0),
    ]) {
      for (final brightness in Brightness.values) {
        testWidgets('$name, ${brightness.name}: nothing overflows', (tester) async {
          await show(tester, effectsSheet(), size: size, textScale: scale, brightness: brightness);
          controller().setOwnSpeed(0.8); // The longest words.
          await settle(tester);
          final speed = tester.getRect(tile('Speed'));
          final pitch = tester.getRect(tile('Pitch'));
          final isOneColumn = scale > 1.3 && size.width < size.height;
          expect(pitch.top == speed.top, !isOneColumn);
          expect(speed.height, greaterThanOrEqualTo(76));
          controller().pickSound('slowed');
          await settle(tester);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
