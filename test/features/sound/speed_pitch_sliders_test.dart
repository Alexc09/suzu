import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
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
import 'package:music_player/data/sound/own_sounds.dart';
import 'package:music_player/features/sound/effects/speed_pitch_sliders.dart';
import 'package:music_player/platform/fake_effects_service.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';

/// Speed and Pitch in the sheet "EQ & FX" (the player's sliders), and the sheet "Speed and pitch".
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

  Finder inSliders(Finder finder) =>
      find.descendant(of: find.byType(SpeedPitchSliders), matching: finder);
  ValueSlider slider(WidgetTester tester, String label) => tester
      .widgetList<ValueSlider>(inSliders(find.byType(ValueSlider)))
      .firstWhere((slider) => slider.label == label);

  /// Drags the slider [label] of EQ & FX to [share] of its width.
  Future<void> dragTo(WidgetTester tester, String label, double share) async {
    final finder = inSliders(find.byType(Slider)).at(label == 'Speed' ? 0 : 1);
    await tester.ensureVisible(finder);
    await tester.pump();
    final box = tester.getRect(finder);
    final gesture = await tester.startGesture(box.centerLeft + const Offset(24, 0));
    await gesture.moveTo(Offset(box.left + 24 + (box.width - 48) * share, box.center.dy));
    await tester.pump();
    await gesture.up();
    await settle(tester);
  }

  testWidgets('nothing set: 1× and 0 st, Reset off, and Pitch follows speed waits for a speed', (
    tester,
  ) async {
    await show(tester, effectsSheet());
    expect(inSliders(find.text('1×')), findsWidgets);
    expect(inSliders(find.text('0 st')), findsWidgets);
    expect(inSliders(find.text('Set a speed first.')), findsWidgets);
    expect(find.text('Effects', skipOffstage: false), findsWidgets);
    expect(find.text('Clear', skipOffstage: false), findsNothing, reason: 'Clear was removed');
  });

  testWidgets('the screen reader hears the names Speed and Pitch once, with their values', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await show(tester, effectsSheet());
    await tester.ensureVisible(inSliders(find.byType(Slider)).last);
    await tester.pump();
    for (final (name, value) in [('Speed', '1×'), ('Pitch', '0 st')]) {
      expect(
        find.semantics.byLabel(name).evaluate().single,
        isSemantics(value: value, isSlider: true),
        reason: name,
      );
      expect(find.semantics.byLabel(value).evaluate(), isEmpty, reason: name);
    }
    semantics.dispose();
  });

  testWidgets('a drag puts the speed in the sound, the bar names it, and Reset takes it out', (
    tester,
  ) async {
    await show(tester, effectsSheet());
    await dragTo(tester, 'Speed', 2 / 3);
    final speed = inSound().speed;
    expect(speed, isNotNull);
    expect(speed, greaterThan(1));
    expect(heard().speed, speed);
    expect(
      find.descendant(of: find.byType(EffectsBar), matching: find.textContaining('Speed ')),
      findsOneWidget,
    );
    expect(inSliders(find.text('Set a speed first.')), findsNothing);
    await tester.tap(find.bySemanticsLabel('Reset speed').first);
    await settle(tester);
    expect((inSound().speed, heard().speed), (null, 1));
  });

  testWidgets('Pitch follows speed greys the pitch slider; off, the pitch moves', (tester) async {
    await show(tester, effectsSheet());
    controller()
      ..setSoundSpeed(0.8)
      ..setSoundPitchFollowsSpeed(isOn: true);
    await settle(tester);
    expect(slider(tester, 'Pitch').onChanged, isNull);
    controller().setSoundPitchFollowsSpeed(isOn: false);
    await settle(tester);
    expect(slider(tester, 'Pitch').onChanged, isNotNull);
    expect(inSliders(find.text('−3.9 st')), findsOneWidget, reason: 'stays where it was heard');
    final pitchSlider = slider(tester, 'Pitch');
    expect(pitchSlider.value, closeTo(-3.86, 0.01));
    // The screen reader asks for the nearest step.
    expect(pitchSlider.valueText(-3.9), '−3.9 st');
    expect(pitchSlider.valueText(-3.76), '−3.8 st');
    expect(pitchSlider.valueText(-3), '−3 st');
    await dragTo(tester, 'Pitch', 5 / 6);
    expect(inSound().pitchSemitones, greaterThan(0));
  });

  testWidgets('− and + move the sound\'s pitch by 0.1, and the changed sound is picked again', (
    tester,
  ) async {
    await show(tester, effectsSheet());
    controller()
      ..setAmount(SoundEffect.reverb, 30)
      ..setSoundPitch(0.3);
    container.read(ownSoundActionsProvider).saveNew('Bright');
    final id = container.read(ownSoundsProvider).all.single.id;
    await settle(tester);
    Future<void> tap(String label) async {
      final button = inSliders(find.byTooltip(label));
      await tester.ensureVisible(button);
      await tester.pump();
      await tester.tap(button);
      await settle(tester);
    }

    await tap('Pitch up');
    expect((inSound().pitchSemitones, heard().pitchHeard), (0.4, 0.4));
    expect(inSliders(find.text('+0.4 st')), findsOneWidget);
    EffectsSummary summary() => container.read(effectsSummaryProvider);
    expect((summary().pickedId, summary().startedFromId), (null, id));
    await tap('Pitch down');
    expect(inSound().pitchSemitones, 0.3);
    expect((summary().pickedId, summary().startedFromId), (id, null));
    for (var i = 0; i < 4; i++) {
      await tap('Pitch down');
    }
    expect(inSound().pitchSemitones, -0.1, reason: 'through 0');
  });

  testWidgets('the user\'s own speed says so above the sliders, which stay at 1×', (tester) async {
    await show(tester, effectsSheet());
    controller().setOwnSpeed(0.8);
    await settle(tester);
    expect(
      find.text('Playing at your own speed 0.8×. Move a slider to make it part of the sound.'),
      findsOneWidget,
    );
    expect(slider(tester, 'Speed').value, 1);
    controller().setSoundSpeed(1.25);
    await settle(tester);
    expect(find.textContaining('Playing at your own'), findsNothing);
    expect(slider(tester, 'Speed').value, 1.25);
  });

  testWidgets('what the sliders set is saved with an own sound', (tester) async {
    await show(tester, effectsSheet());
    await dragTo(tester, 'Speed', 1 / 6);
    final speed = inSound().speed;
    expect(speed, lessThan(1));
    container.read(ownSoundActionsProvider).saveNew('Slow');
    final saved = container.read(ownSoundsProvider).all.single;
    expect((saved.name, saved.content.speedPitch.speed), ('Slow', speed));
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

    testWidgets('shows the same values as EQ & FX while the sound sets them', (tester) async {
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
      for (final change in <VoidCallback>[
        () => controller().pickSound('nightcore'),
        () => controller().setSoundPitch(-2),
        () => controller().setSoundSpeed(0.75),
      ]) {
        change();
        await settle(tester);
        final sliders = tester.widgetList<ValueSlider>(find.byType(ValueSlider)).toList();
        expect(sliders.length, 4);
        expect((sliders[0].value, sliders[1].value), (sliders[2].value, sliders[3].value));
      }
    });
  });
}
