import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/data/playback/speed_pitch_controller.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/data/sound/effects_controller.dart';
import 'package:music_player/core/speed_pitch/value_slider.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/features/sound/effects/clip_under_pinned.dart';
import 'package:music_player/features/sound/effects/effect_settings_control.dart';
import 'package:music_player/features/sound/effects/effect_settings_panel.dart';
import 'package:music_player/features/sound/effects/effect_tile.dart';
import 'package:music_player/features/sound/effects/effects_bar.dart';
import 'package:music_player/features/sound/effects/effects_sheet.dart';
import 'package:music_player/features/sound/effects/ready_made_chips.dart';
import 'package:music_player/platform/fake_effects_service.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';

/// The sheet "EQ & FX" (design §1j): tiles by tap and drag, the ready-made chips, the bar, Clear with
/// Undo after the sheet closed, the line for a mono song, and the layouts.
void main() {
  late FakeEffectsService effects;
  late FakeSoundService sound;
  late List<SpeedPitch> sent;

  setUpAll(loadAppFonts);
  setUp(() {
    effects = FakeEffectsService();
    sound = FakeSoundService();
    sent = [];
  });
  tearDown(() {
    effects.dispose();
    sound.dispose();
  });

  Widget app({Brightness brightness = Brightness.light, double textScale = 1}) => ProviderScope(
    overrides: [
      sharedSettingsStoreProvider.overrideWithValue(InMemorySettingsStore()),
      effectsServiceProvider.overrideWithValue(effects),
      soundServiceProvider.overrideWithValue(sound),
      sendSpeedPitchProvider.overrideWithValue((value) async => sent.add(value)),
    ],
    child: themedApp(
      Builder(
        builder: (context) => Center(
          child: TextButton(onPressed: () => showEffectsSheet(context), child: const Text('open')),
        ),
      ),
      brightness: brightness,
      textScale: textScale,
      disableAnimations: true,
    ),
  );

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  Future<void> open(
    WidgetTester tester, {
    Size size = phoneSize,
    Brightness brightness = Brightness.light,
    double textScale = 1,
  }) async {
    usePhoneWindow(tester, size: size);
    await tester.pumpWidget(app(brightness: brightness, textScale: textScale));
    await settle(tester);
    await tester.tap(find.text('open'));
    await settle(tester);
    expect(find.byType(EffectsSheet), findsOneWidget);
  }

  const effectNamed = {
    'Reverb': SoundEffect.reverb,
    'Delay': SoundEffect.delay,
    'Chorus': SoundEffect.chorus,
    'Flanger': SoundEffect.flanger,
    'Lower the vocals': SoundEffect.lowerVocals,
    'Stereo width': SoundEffect.stereoWidth,
    'Lo-fi': SoundEffect.lofi,
  };
  Finder tile(String name) => find.byWidgetPredicate(
    (widget) => widget is EffectTile && widget.effect == effectNamed[name],
  );
  Finder chip(String name) =>
      find.descendant(of: find.byType(ReadyMadeChips), matching: find.text(name));
  bool plays(SpeedPitch value, {required double speed, required double pitch}) =>
      value.speed == speed && value.pitchSemitones == pitch;
  Rect sheetRect(WidgetTester tester) => tester.getRect(find.byType(EffectsSheet));
  final sheetList = find.descendant(
    of: find.byType(EffectsSheet),
    matching: find.byWidgetPredicate(
      (widget) => widget is Scrollable && widget.axisDirection == AxisDirection.down,
    ),
  );

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5)); // Lets the message's timer end.
  }

  group('tiles', () {
    testWidgets('a tap switches on with the start amount and off again', (tester) async {
      await open(tester);
      await tester.tap(tile('Delay'));
      await settle(tester);
      expect(effects.effects.delay, 30);
      expect(effects.effects.isOn, isTrue);
      expect(find.text('Delay'), findsWidgets);
      await tester.tap(tile('Delay'));
      await settle(tester);
      expect(effects.effects.delay, 0);
      await finish(tester);
    });

    testWidgets('a sideways drag sets the amount in steps of 5 and never moves the sheet', (
      tester,
    ) async {
      await open(tester);
      final before = sheetRect(tester);
      final box = tester.getRect(tile('Chorus'));
      final gesture = await tester.startGesture(box.centerLeft + const Offset(4, 0));
      await gesture.moveBy(const Offset(20, 3));
      await tester.pump();
      await gesture.moveTo(Offset(box.left + box.width * 0.62, box.center.dy + 10));
      await tester.pump();
      expect(sheetRect(tester), before);
      await gesture.up();
      await settle(tester);
      expect(effects.effects.chorus, 60);
      expect(effects.effects.chorus % 5, 0);
      // Back to the left edge: off.
      final again = await tester.startGesture(box.center);
      await again.moveBy(const Offset(-20, 0));
      await again.moveTo(box.centerLeft - const Offset(30, 0));
      await again.up();
      await settle(tester);
      expect(effects.effects.chorus, 0);
      // A tap brings back the amount from before that drag, not the last step it passed.
      await tester.tap(tile('Chorus'));
      await settle(tester);
      expect(effects.effects.chorus, 60);
      expect(sheetRect(tester), before);
      await finish(tester);
    });

    testWidgets('stereo width catches the original within 10', (tester) async {
      await open(tester);
      final box = tester.getRect(tile('Stereo width'));
      final gesture = await tester.startGesture(box.centerRight - const Offset(4, 0));
      await gesture.moveBy(const Offset(-20, 0));
      await gesture.moveTo(Offset(box.left + box.width * 0.53, box.center.dy));
      await gesture.up();
      await settle(tester);
      expect(effects.effects.stereoWidth, 0, reason: '+6 is caught at the original');
      await finish(tester);
    });

    testWidgets('up or down on a tile with nothing to scroll leaves the sheet open where it is', (
      tester,
    ) async {
      await open(tester);
      expect(
        tester.state<ScrollableState>(sheetList.first).position.maxScrollExtent,
        0,
        reason: 'everything fits on this tall screen',
      );
      final before = sheetRect(tester);
      final gesture = await tester.startGesture(tester.getCenter(tile('Flanger')));
      for (var i = 0; i < 10; i++) {
        await gesture.moveBy(const Offset(0, 30));
        await tester.pump();
        expect(sheetRect(tester), before);
      }
      await gesture.up();
      await settle(tester);
      expect(find.byType(EffectsSheet), findsOneWidget);
      expect(sheetRect(tester), before);
      expect(effects.effects.flanger, 0, reason: 'not a tap');
      await finish(tester);
    });

    testWidgets('up and down on a tile scrolls the sheet when it is taller than the screen', (
      tester,
    ) async {
      await open(tester, size: const Size(360, 640));
      final position = tester.state<ScrollableState>(sheetList.first).position;
      expect(position.maxScrollExtent, greaterThan(0));
      final before = sheetRect(tester);
      final gesture = await tester.startGesture(tester.getCenter(tile('Delay')));
      for (var i = 0; i < 6; i++) {
        await gesture.moveBy(const Offset(0, -25));
        await tester.pump();
      }
      await gesture.up();
      await settle(tester);
      expect(position.pixels, greaterThan(0));
      expect(sheetRect(tester), before);
      expect(effects.effects.delay, 0);
      await finish(tester);
    });
  });

  group('ready-made and the bar', () {
    testWidgets('Slowed + reverb lends the speed and pitch; a second tap clears and gives them '
        'back', (tester) async {
      await open(tester);
      expect(
        find.text('Tap a tile to switch it on. Drag it sideways to set how much.'),
        findsOneWidget,
      );
      await tester.tap(chip('Slowed + reverb'));
      await settle(tester);
      expect(effects.effects.reverb, 40);
      expect(effects.effects.room, ReverbRoom.hall);
      expect(plays(sent.last, speed: 0.85, pitch: SpeedPitch.recordPitchOf(0.85)), isTrue);
      await tester.tap(chip('Slowed + reverb'));
      await settle(tester);
      expect(effects.effects.reverb, 0);
      expect(plays(sent.last, speed: 1, pitch: 0), isTrue);
      await finish(tester);
    });

    testWidgets('the switch plays the original with the normal speed, and on again', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(chip('Slowed + reverb'));
      await settle(tester);
      await tester.tap(find.text('Effects'));
      await settle(tester);
      expect(effects.effects.isOn, isFalse);
      expect(effects.effects.reverb, 40, reason: 'kept for on');
      expect(find.text('Off. You hear the original.'), findsOneWidget);
      expect(plays(sent.last, speed: 1, pitch: 0), isTrue);
      await tester.tap(find.text('Effects'));
      await settle(tester);
      expect(effects.effects.isOn, isTrue);
      expect(plays(sent.last, speed: 0.85, pitch: SpeedPitch.recordPitchOf(0.85)), isTrue);
      await finish(tester);
    });

    testWidgets('Clear, then Undo on the page after the sheet closed', (tester) async {
      await open(tester);
      await tester.tap(tile('Lo-fi'));
      await tester.tap(tile('Delay'));
      await settle(tester);
      expect(effects.effects, const SoundEffects(isOn: true, delay: 30, lofi: 50));
      await tester.tap(find.text('Clear'));
      await settle(tester);
      expect(effects.effects, const SoundEffects(room: ReverbRoom.stage));
      expect(find.text('Effects cleared'), findsOneWidget);
      Navigator.of(tester.element(find.byType(EffectsSheet))).pop();
      await settle(tester);
      expect(find.byType(EffectsSheet), findsNothing);
      expect(find.text('Effects cleared'), findsOneWidget, reason: 'moved to the page');
      await tester.tap(find.text('Undo'));
      await settle(tester);
      expect(effects.effects, const SoundEffects(isOn: true, delay: 30, lofi: 50));
      await finish(tester);
    });
  });

  group('ready-made icons', () {
    // In the design's order.
    const iconOf = {
      'Slowed + reverb': AppIcons.nightlight,
      'Nightcore': AppIcons.bolt,
      'Vaporwave': AppIcons.wbTwilight,
      'Lo-fi': AppIcons.album,
      'Old radio': AppIcons.settingsInputAntenna,
      'Dreamy': AppIcons.cloud,
      'Cathedral': AppIcons.church,
      'Sing along': AppIcons.micExternalOn,
    };
    Icon iconIn(WidgetTester tester, String name) => tester.widget<Icon>(
      find.descendant(
        of: find.ancestor(of: chip(name), matching: find.byType(InkWell)).first,
        matching: find.byType(Icon),
      ),
    );

    for (final variant in themeVariants) {
      testWidgets('${variant.name}: each chip shows its icon at 1.3 times the text, and the picked '
          'one shows the check in its place', (tester) async {
        await open(tester, brightness: variant.brightness, textScale: variant.textScale);
        final textSize = variant.textScale * tester.widget<Text>(chip('Lo-fi')).style!.fontSize!;
        for (final MapEntry(key: name, value: icon) in iconOf.entries) {
          final shown = iconIn(tester, name);
          expect(shown.icon, icon, reason: name);
          expect(shown.size, closeTo(textSize * 1.3, 0.01), reason: name);
          expect(shown.color, tester.widget<Text>(chip(name)).style!.color, reason: name);
        }
        final before = tester.getSize(chip('Lo-fi'));
        await tester.ensureVisible(chip('Lo-fi'));
        await tester.pump();
        await tester.tap(chip('Lo-fi'));
        await settle(tester);
        final picked = iconIn(tester, 'Lo-fi');
        expect(picked.icon, AppIcons.check);
        expect(picked.size, closeTo(textSize * 1.3, 0.01));
        expect(find.byIcon(AppIcons.album), findsNothing);
        expect(tester.getSize(chip('Lo-fi')), before);
        for (final name in iconOf.keys.where((name) => name != 'Lo-fi')) {
          expect(iconIn(tester, name).icon, iconOf[name], reason: name);
        }
        expect(tester.takeException(), isNull);
        await finish(tester);
      });

      testWidgets('${variant.name}: nine chips in the design\'s order; the edge with more behind '
          'it fades, and a picked chip is scrolled whole into sight', (tester) async {
        await open(tester, brightness: variant.brightness, textScale: variant.textScale);
        final lefts = [for (final name in iconOf.keys) tester.getTopLeft(chip(name)).dx];
        expect(lefts, [...lefts]..sort(), reason: 'in order from the start');
        ChipRowFadeState fade() => tester.state<ChipRowFadeState>(find.byType(ChipRowFade));
        expect([fade().isMoreAtStart, fade().isMoreAtEnd], [false, true]);
        final row = tester.getRect(find.byType(ReadyMadeChips));

        // Out of sight at the end (as after a restore); picked, it comes in.
        ProviderScope.containerOf(
          tester.element(find.byType(EffectsSheet)),
        ).read(effectsProvider.notifier).pickReadyMade('cathedral');
        await settle(tester);
        expect(effects.effects.reverb, 65, reason: 'Cathedral picked');
        final picked = tester.getRect(
          find.ancestor(of: chip('Cathedral'), matching: find.byType(InkWell)).first,
        );
        expect(picked.left, greaterThanOrEqualTo(row.left - 0.01));
        expect(picked.right, lessThanOrEqualTo(row.right + 0.01));
        expect(fade().isMoreAtStart, isTrue);

        await tester.drag(find.byType(ReadyMadeChips), const Offset(-3000, 0));
        await settle(tester);
        expect([fade().isMoreAtStart, fade().isMoreAtEnd], [true, false]);
        expect(tester.takeException(), isNull);
        await finish(tester);
      });
    }

    testWidgets(
      'larger text widens the chips: the picked one is measured again and kept in sight',
      (tester) async {
        var scale = 1.0;
        late StateSetter setScale;
        usePhoneWindow(tester);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedSettingsStoreProvider.overrideWithValue(InMemorySettingsStore()),
              effectsServiceProvider.overrideWithValue(effects),
              soundServiceProvider.overrideWithValue(sound),
              sendSpeedPitchProvider.overrideWithValue((value) async => sent.add(value)),
            ],
            child: StatefulBuilder(
              builder: (context, setState) {
                setScale = setState;
                return themedApp(
                  Builder(
                    builder: (context) => Center(
                      child: TextButton(
                        onPressed: () => showEffectsSheet(context),
                        child: const Text('open'),
                      ),
                    ),
                  ),
                  textScale: scale,
                  disableAnimations: true,
                );
              },
            ),
          ),
        );
        await settle(tester);
        await tester.tap(find.text('open'));
        await settle(tester);
        await tester.ensureVisible(chip('Old radio'));
        await tester.pump();
        await tester.tap(chip('Old radio'));
        await settle(tester);
        Rect chipRect() => tester.getRect(
          find.ancestor(of: chip('Old radio'), matching: find.byType(InkWell)).first,
        );
        final row = tester.getRect(find.byType(ReadyMadeChips));
        setScale(() => scale = 2);
        await settle(tester);
        expect(chipRect().right, lessThanOrEqualTo(row.right + 0.01));
        expect(chipRect().left, greaterThanOrEqualTo(row.left - 0.01));
        await finish(tester);
      },
    );

    testWidgets('landscape: the chips wrap, without the fade', (tester) async {
      await open(tester, size: const Size(800, 360));
      expect(find.byType(ChipRowFade), findsNothing);
      for (final name in iconOf.keys) {
        expect(chip(name), findsOneWidget, reason: name);
      }
      expect(tester.takeException(), isNull);
      await finish(tester);
    });
  });

  group('mono song', () {
    const monoLine =
        'This song is mono. Stereo width won’t change it, and Lower the vocals works only a little.';
    const bothOn = SoundEffects(isOn: true, lowerVocals: 80, stereoWidth: 40);

    Future<void> openToFirstFrame(WidgetTester tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(app());
      await settle(tester);
      await tester.tap(find.text('open'));
      // Frame by frame until the sheet is first built.
      for (var frame = 0; frame < 20 && find.byType(EffectsSheet).evaluate().isEmpty; frame++) {
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        await tester.pump();
      }
    }

    testWidgets('the line is there from the first frame, with both effects off', (tester) async {
      effects.playSong(isMono: true);
      await openToFirstFrame(tester);
      expect(find.byType(EffectsSheet), findsOneWidget);
      expect(find.text(monoLine), findsOneWidget);
      await settle(tester);
      expect(find.text(monoLine), findsOneWidget);
      await finish(tester);
    });

    testWidgets('the line is there with both effects on', (tester) async {
      effects
        ..effects = bothOn
        ..playSong(isMono: true);
      await open(tester);
      expect(effects.effects, bothOn, reason: 'nothing changed them');
      expect(find.text(monoLine), findsOneWidget);
      await finish(tester);
    });

    testWidgets('switching the effects on or off moves no tile and keeps one line', (tester) async {
      effects.playSong(isMono: true);
      await open(tester);
      final places = {for (final name in effectNamed.keys) name: tester.getRect(tile(name))};
      final linePlace = tester.getRect(find.text(monoLine));
      for (final name in ['Lower the vocals', 'Stereo width', 'Lower the vocals']) {
        await tester.tap(tile(name));
        await tester.pump();
        for (final entry in places.entries) {
          expect(tester.getRect(tile(entry.key)), entry.value, reason: '${entry.key} after $name');
        }
        expect(tester.getRect(find.text(monoLine)), linePlace);
      }
      await settle(tester);
      expect(effects.effects.stereoWidth, 40);
      expect(effects.effects.lowerVocals, 0);
      expect(find.text(monoLine), findsOneWidget);
      await finish(tester);
    });

    testWidgets('a stereo song has no line, with the effects off or on', (tester) async {
      await open(tester);
      expect(find.textContaining('This song is mono'), findsNothing);
      await tester.tap(tile('Lower the vocals'));
      await tester.tap(tile('Stereo width'));
      await settle(tester);
      expect(effects.effects.stereoWidth, 40);
      expect(find.textContaining('This song is mono'), findsNothing);
      await finish(tester);
    });

    testWidgets('the next song never adds or removes the line while the sheet is open', (
      tester,
    ) async {
      await open(tester);
      effects.playSong(isMono: true);
      await settle(tester);
      expect(find.text(monoLine), findsNothing, reason: 'opened on a stereo song');
      await finish(tester);
      await open(tester);
      expect(find.text(monoLine), findsOneWidget, reason: 'opened again on the mono song');
      effects.playSong(isMono: false);
      await settle(tester);
      expect(find.text(monoLine), findsOneWidget);
      await finish(tester);
    });

    for (final variant in themeVariants) {
      testWidgets('${variant.name}: the line fits and nothing overflows', (tester) async {
        effects
          ..effects = bothOn
          ..playSong(isMono: true);
        await open(tester, brightness: variant.brightness, textScale: variant.textScale);
        await tester.ensureVisible(find.text(monoLine));
        await tester.pump();
        expect(tester.takeException(), isNull);
        final line = tester.getRect(find.text(monoLine));
        final lastTile = tester.getRect(tile('Lo-fi'));
        expect(line.top, greaterThanOrEqualTo(lastTile.bottom), reason: 'below the tiles');
        final text = tester.widget<Text>(find.text(monoLine));
        final scheme = Theme.of(tester.element(find.text(monoLine))).colorScheme;
        expect(text.style?.color, scheme.onSurface);
        expect(text.style?.fontSize, 13);
        await finish(tester);
      });
    }
  });

  group('each effect\'s settings', () {
    EffectsController controllerOf(WidgetTester tester) => ProviderScope.containerOf(
      tester.element(find.byType(EffectsSheet)),
    ).read(effectsProvider.notifier);
    Finder control(String name) =>
        find.descendant(of: tile(name), matching: find.byType(EffectSettingsButton));
    Finder dot(String name) => find.descendant(
      of: tile(name),
      matching: find.byKey(const ValueKey('effect-settings-dot')),
    );
    final panel = find.byType(EffectSettingsPanel);
    Finder slider(String name) => find.descendant(
      of: panel,
      matching: find.byWidgetPredicate((widget) => widget is ValueSlider && widget.label == name),
    );
    Future<void> toggle(WidgetTester tester, String name) async {
      await tester.ensureVisible(control(name));
      await tester.pump();
      await tester.tap(control(name));
      await settle(tester);
    }

    SoundEffect? openTitle(WidgetTester tester) =>
        panel.evaluate().isEmpty ? null : tester.widget<EffectSettingsPanel>(panel).effect;

    testWidgets('the control opens the settings in place below the row at full width, the same '
        'control closes them, and only one is open', (tester) async {
      await open(tester);
      expect(panel, findsNothing);
      await toggle(tester, 'Delay');
      expect(openTitle(tester), SoundEffect.delay);
      expect(find.text('Delay settings'), findsOneWidget);
      final settings = tester.getRect(panel);
      final reverb = tester.getRect(tile('Reverb'));
      expect(settings.left, reverb.left);
      expect(settings.right, reverb.right, reason: 'as wide as the tiles');
      expect(settings.top, greaterThan(tester.getRect(tile('Chorus')).bottom));
      expect(settings.bottom, lessThan(tester.getRect(tile('Flanger')).top));
      expect(effects.effects.delay, 0, reason: 'the control does not switch the effect on');

      await toggle(tester, 'Lo-fi');
      expect(find.byType(EffectSettingsPanel), findsOneWidget);
      expect(openTitle(tester), SoundEffect.lofi);
      expect(find.text('Delay settings'), findsNothing);
      expect(tester.getRect(panel).top, greaterThan(tester.getRect(tile('Lo-fi')).bottom));

      await toggle(tester, 'Lo-fi');
      expect(panel, findsNothing);
      await finish(tester);
    });

    testWidgets('the tile keeps its tap, and a drag that starts on the control does nothing', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(tile('Chorus'));
      await settle(tester);
      expect(effects.effects.chorus, 40);
      expect(panel, findsNothing);
      final start = tester.getCenter(control('Chorus'));
      final gesture = await tester.startGesture(start);
      await gesture.moveBy(const Offset(-20, 0));
      await gesture.moveTo(tester.getRect(tile('Chorus')).centerLeft);
      await gesture.up();
      await settle(tester);
      expect(effects.effects.chorus, 40);
      expect(panel, findsNothing);
      await finish(tester);
    });

    testWidgets('on a short screen the sheet scrolls to show the settings and keeps the tile in '
        'sight below the bar', (tester) async {
      effects.effects = const SoundEffects(isOn: true, lofi: 60);
      await open(tester, size: const Size(360, 640));
      final position = tester.state<ScrollableState>(sheetList.first).position;
      for (final name in ['Lo-fi', 'Reverb', 'Stereo width']) {
        await tester.ensureVisible(control(name));
        await tester.pump();
        final before = position.pixels;
        await tester.tap(control(name));
        await settle(tester);
        final bar = tester.getRect(find.byKey(const GlobalObjectKey(EffectsBar)));
        final view = tester.getRect(sheetList.first);
        expect(tester.getRect(tile(name)).top, greaterThanOrEqualTo(bar.bottom), reason: name);
        if (name == 'Lo-fi') expect(position.pixels, greaterThan(before));
        expect(tester.getRect(tile(name)).bottom, lessThanOrEqualTo(view.bottom), reason: name);
        final shown = tester.getRect(panel);
        expect(
          shown.bottom <= view.bottom || tester.getRect(tile(name)).top - bar.bottom < 16,
          isTrue,
          reason: '$name: the whole panel, or the tile right under the bar',
        );
      }
      await finish(tester);
    });

    for (final variant in themeVariants) {
      testWidgets(
        '${variant.name}: tiles that scroll up under the pinned bar are not drawn there',
        (tester) async {
          effects.effects = const SoundEffects(isOn: true, lofi: 60);
          await open(tester, brightness: variant.brightness, textScale: variant.textScale);
          await toggle(tester, 'Lo-fi');
          await tester.drag(sheetList.first, const Offset(0, -300));
          await settle(tester);

          final bar = tester.getRect(find.byKey(const GlobalObjectKey(EffectsBar)));
          final scrolledUnder = [
            for (final name in effectNamed.keys)
              if (tile(name).evaluate().isNotEmpty && tester.getRect(tile(name)).top < bar.bottom)
                name,
          ];
          expect(scrolledUnder, isNotEmpty, reason: 'some tile lies under the bar');
          final clip = tester.renderObject<RenderSliver>(find.byType(ClipUnderPinned));
          final overlap = clip.constraints.overlap;
          expect(overlap, greaterThan(0));
          final clips = tester.layers.whereType<ClipRectLayer>().map(
            (layer) => layer.clipRect!.top,
          );
          expect(clips, contains(moreOrLessEquals(overlap)), reason: 'drawn only below the bar');
          await finish(tester);
        },
      );
    }

    testWidgets('each effect has its knobs with the engine\'s ranges', (tester) async {
      const tuning = EffectsTuning();
      const sliders = {
        'Reverb': {
          'Decay': EffectSetting.reverbDecay,
          'Pre-delay': EffectSetting.reverbPreDelay,
          'High cut': EffectSetting.reverbHighCut,
          'Size': EffectSetting.reverbSize,
        },
        'Delay': {'Feedback': EffectSetting.delayFeedback, 'Tone': EffectSetting.delayTone},
        'Chorus': {'Rate': EffectSetting.chorusRate, 'Depth': EffectSetting.chorusDepth},
        'Flanger': {
          'Rate': EffectSetting.flangerRate,
          'Depth': EffectSetting.flangerDepth,
          'Feedback': EffectSetting.flangerFeedback,
        },
        'Lo-fi': {
          'Low-pass': EffectSetting.lofiCutoff,
          'Wow & flutter': EffectSetting.lofiWowFlutter,
          'Drive': EffectSetting.lofiDrive,
          'Vinyl crackle': EffectSetting.lofiCrackle,
          'Tape hiss': EffectSetting.lofiHiss,
        },
        'Lower the vocals': {'Cut': EffectSetting.vocalsCut},
        'Stereo width': {'Mono bass': EffectSetting.widthMonoBass},
      };
      const others = {
        'Delay': ['Time', '¼ beat', '½ beat', '¾ beat', '1 beat', 'Ping-pong'],
        'Lower the vocals': ['Band', 'Narrow', 'Normal', 'Wide'],
      };
      await open(tester);
      for (final MapEntry(key: effect, value: knobs) in sliders.entries) {
        await toggle(tester, effect);
        expect(find.text('$effect settings'), findsOneWidget);
        expect(
          find.descendant(of: panel, matching: find.byType(ValueSlider)),
          findsNWidgets(knobs.length),
          reason: effect,
        );
        for (final MapEntry(key: name, value: setting) in knobs.entries) {
          final shown = tester.widget<ValueSlider>(slider(name));
          final range = tuning.settingOf(setting);
          final byOctaves = setting == EffectSetting.reverbHighCut;
          double place(double value) => byOctaves ? math.log(value) / math.ln2 : value;
          expect(
            (shown.min, shown.max),
            (place(range.min), place(range.max)),
            reason: '$effect $name',
          );
          expect(shown.divisions, ((range.max - range.min) / range.step).round());
        }
        for (final word in others[effect] ?? const <String>[]) {
          expect(find.descendant(of: panel, matching: find.text(word)), findsOneWidget);
        }
      }
      // The engine's ranges where the design's differ.
      await toggle(tester, 'Delay');
      final feedback = tester.widget<ValueSlider>(slider('Feedback'));
      expect((feedback.min, feedback.max), (5, 90));
      expect(find.text('35%'), findsOneWidget, reason: 'its standard');
      await toggle(tester, 'Flanger');
      final ring = tester.widget<ValueSlider>(slider('Feedback'));
      expect((ring.min, ring.max), (0, 95));
      await finish(tester);
    });

    testWidgets('High cut lies on its slider by octaves', (tester) async {
      await open(tester);
      await toggle(tester, 'Reverb');
      final shown = tester.widget<ValueSlider>(slider('High cut'));
      shown.onChanged((shown.min + shown.max) / 2);
      await settle(tester);
      // Halfway between 2 and 16 kHz by octaves is 5.66 kHz, in 100 Hz steps.
      expect(controllerOf(tester).settingOf(EffectSetting.reverbHighCut), 5700);
      await finish(tester);
    });

    testWidgets('choices, the switch and a live slider send at once', (tester) async {
      await open(tester);
      final controller = controllerOf(tester);
      await toggle(tester, 'Delay');
      await tester.tap(find.text('¼ beat'));
      await settle(tester);
      expect(effects.effects.settings[EffectSetting.delayTime], 0.25);
      await tester.tap(find.text('Ping-pong'));
      await settle(tester);
      expect(effects.effects.settings[EffectSetting.delayPingPong], 1);

      final tone = tester.getRect(slider('Tone'));
      final gesture = await tester.startGesture(tone.center);
      await gesture.moveTo(tone.center + Offset(tone.width / 4, 0));
      await tester.pump();
      expect(controller.settingOf(EffectSetting.delayTone), greaterThan(60));
      await gesture.up();
      await settle(tester);
      expect(effects.effects.delay, 0, reason: 'settings wait while the effect is off');
      await finish(tester);
    });

    testWidgets('Decay, Pre-delay and Size are sent when the finger lets go; the number follows '
        'the finger', (tester) async {
      await open(tester);
      final controller = controllerOf(tester);
      await toggle(tester, 'Reverb');
      for (final (name, setting, standardText) in [
        ('Decay', EffectSetting.reverbDecay, '1.2 s'),
        ('Pre-delay', EffectSetting.reverbPreDelay, '18 ms'),
        ('Size', EffectSetting.reverbSize, '50%'),
      ]) {
        await tester.ensureVisible(slider(name));
        await tester.pump();
        final before = controller.settingOf(setting);
        final line = tester.getRect(slider(name));
        final gesture = await tester.startGesture(line.topCenter + const Offset(0, 24));
        await gesture.moveTo(line.topRight + const Offset(-30, 24));
        await tester.pump();
        expect(controller.settingOf(setting), before, reason: '$name not yet sent');
        expect(effects.effects.settings.containsKey(setting), isFalse, reason: name);
        expect(
          find.descendant(of: panel, matching: find.text(standardText)),
          findsNothing,
          reason: '$name: the number follows the finger',
        );
        await gesture.up();
        await settle(tester);
        expect(controller.settingOf(setting), greaterThan(before), reason: name);
        expect(effects.effects.settings.containsKey(setting), isTrue, reason: name);
      }
      // High cut is live.
      await tester.ensureVisible(slider('High cut'));
      await tester.pump();
      final line = tester.getRect(slider('High cut'));
      final gesture = await tester.startGesture(line.topCenter + const Offset(0, 24));
      await gesture.moveTo(line.topRight + const Offset(-30, 24));
      await tester.pump();
      expect(effects.effects.settings.containsKey(EffectSetting.reverbHighCut), isTrue);
      await gesture.up();
      await finish(tester);
    });

    testWidgets('"Standard sound" is dimmed while standard, and sets the settings back but not '
        'the amount', (tester) async {
      effects.effects = const SoundEffects(isOn: true, chorus: 60);
      await open(tester);
      final controller = controllerOf(tester);
      await toggle(tester, 'Chorus');
      Opacity dimming() => tester.widget<Opacity>(
        find.ancestor(of: find.text('Standard sound'), matching: find.byType(Opacity)).first,
      );
      TextButton button() => tester.widget<TextButton>(
        find.ancestor(of: find.text('Standard sound'), matching: find.byType(TextButton)),
      );
      expect(dimming().opacity, 0.45);
      expect(button().onPressed, isNull);
      controller.setSetting(EffectSetting.chorusDepth, 80);
      await settle(tester);
      expect(dimming().opacity, 1);
      await tester.tap(find.text('Standard sound'));
      await settle(tester);
      expect(effects.effects.settings, isEmpty);
      expect(effects.effects.chorus, 60);
      expect(dimming().opacity, 0.45);
      await finish(tester);
    });

    testWidgets('a changed effect shows a dot on its control and reads "own settings" and '
        '"settings, changed"', (tester) async {
      final semantics = tester.ensureSemantics();
      await open(tester);
      final controller = controllerOf(tester);
      String readOut() => tester
          .getSemantics(
            find.descendant(
              of: tile('Delay'),
              matching: find.byWidgetPredicate(
                (widget) => widget is Semantics && (widget.properties.slider ?? false),
              ),
            ),
          )
          .getSemanticsData()
          .value;
      controller.setAmount(SoundEffect.delay, 50);
      await settle(tester);
      expect(dot('Delay'), findsNothing);
      expect(readOut(), '50%');
      expect(tester.getSemantics(control('Delay')).label, 'Delay settings');

      controller.setSetting(EffectSetting.delayFeedback, 60);
      await settle(tester);
      expect(dot('Delay'), findsWidgets);
      expect(dot('Chorus'), findsNothing);
      expect(readOut(), '50%, own settings');
      expect(tester.getSemantics(control('Delay')).label, 'Delay settings, changed');

      controller.resetSettings(SoundEffect.delay);
      await settle(tester);
      expect(dot('Delay'), findsNothing);
      expect(readOut(), '50%');
      semantics.dispose();
      await finish(tester);
    });

    testWidgets('a ready-made sound\'s knobs show the dot and "Set by Cathedral."; a change to '
        'one un-picks and takes the line away, the dot stays', (tester) async {
      await open(tester);
      await tester.ensureVisible(chip('Cathedral'));
      await tester.pump();
      await tester.tap(chip('Cathedral'));
      await settle(tester);
      expect(dot('Reverb'), findsWidgets);
      expect(dot('Delay'), findsNothing);

      await toggle(tester, 'Reverb');
      expect(find.text('Set by Cathedral.'), findsOneWidget);
      final setBy = tester.getRect(find.text('Set by Cathedral.'));
      expect(
        setBy.top,
        lessThan(
          tester
              .getRect(
                find.text(
                  'Small room, Stage and Hall each start from their own '
                  'settings.',
                ),
              )
              .top,
        ),
        reason: 'the first line',
      );
      expect(tester.widget<EffectSettingsPanel>(panel).effect, SoundEffect.reverb);
      expect(controllerOf(tester).settingOf(EffectSetting.reverbDecay), 7);

      await toggle(tester, 'Delay');
      expect(find.text('Set by Cathedral.'), findsNothing, reason: 'Cathedral leaves Delay off');

      await toggle(tester, 'Reverb');
      controllerOf(tester).setSetting(EffectSetting.reverbDecay, 6);
      await settle(tester);
      expect(find.text('Set by Cathedral.'), findsNothing);
      expect(dot('Reverb'), findsWidgets);
      expect(
        ProviderScope.containerOf(
          tester.element(find.byType(EffectsSheet)),
        ).read(effectsSummaryProvider).pickedId,
        isNull,
      );
      await finish(tester);
    });

    testWidgets('TalkBack: the control is a button that says whether it is open, and a slider '
        'reads its name and value; a step sends Decay at once', (tester) async {
      final semantics = tester.ensureSemantics();
      await open(tester);
      expect(
        tester.getSemantics(control('Lo-fi')),
        matchesSemantics(
          label: 'Lo-fi settings',
          isButton: true,
          hasExpandedState: true,
          hasTapAction: true,
        ),
      );
      await tester.ensureVisible(control('Reverb'));
      await tester.pump();
      tester.semantics.tap(
        find.semantics.byPredicate(
          (node) =>
              node.label == 'Reverb settings' &&
              node.getSemanticsData().hasAction(SemanticsAction.tap),
        ),
      );
      await settle(tester);
      expect(panel, findsOneWidget);
      expect(
        tester.getSemantics(control('Reverb')),
        matchesSemantics(
          label: 'Reverb settings',
          isButton: true,
          hasExpandedState: true,
          isExpanded: true,
          hasTapAction: true,
        ),
      );
      // As on the equalizer page: the name on the slider's group, the value on the slider.
      final decayGroup = tester.getSemantics(
        find.descendant(of: slider('Decay'), matching: find.byType(Slider)),
      );
      expect(decayGroup.label, 'Decay');
      final decay = find.semantics.byPredicate(
        (node) =>
            node.getSemanticsData().hasAction(SemanticsAction.increase) &&
            node.getSemanticsData().value == '1.2 s',
      );
      expect(decay.evaluate(), hasLength(1));
      tester.semantics.increase(decay);
      await settle(tester);
      expect(effects.effects.settings[EffectSetting.reverbDecay], greaterThan(1.2));
      semantics.dispose();
      await finish(tester);
    });

    for (final variant in themeVariants) {
      testWidgets('${variant.name}: every effect\'s settings fit and nothing overflows', (
        tester,
      ) async {
        await open(tester, brightness: variant.brightness, textScale: variant.textScale);
        for (final name in effectNamed.keys) {
          await toggle(tester, name);
          expect(panel, findsOneWidget, reason: name);
          expect(tester.takeException(), isNull, reason: name);
        }
        await expectAccessibleTapTargets(tester);
        await finish(tester);
      });
    }

    testWidgets('landscape: below the row in the tiles\' column, pointing at the third tile', (
      tester,
    ) async {
      await open(tester, size: const Size(800, 360));
      await toggle(tester, 'Flanger');
      expect(tester.takeException(), isNull);
      final settings = tester.getRect(panel);
      expect(settings.left, tester.getRect(tile('Delay')).left);
      expect(settings.right, tester.getRect(tile('Flanger')).right);
      expect(settings.top, greaterThan(tester.getRect(tile('Flanger')).bottom));
      await finish(tester);
    });
  });

  group('layouts', () {
    Future<void> setSome(WidgetTester tester) async {
      for (final name in ['Reverb', 'Stereo width', 'Lower the vocals']) {
        await tester.ensureVisible(tile(name));
        await tester.pump();
        await tester.tap(tile(name), warnIfMissed: false);
      }
      await settle(tester);
      expect(effects.effects.stereoWidth, 40);
    }

    double topOf(WidgetTester tester, String name) => tester.getRect(tile(name)).top;

    for (final variant in themeVariants) {
      testWidgets('${variant.name}: whole, and nothing overflows', (tester) async {
        await open(tester, brightness: variant.brightness, textScale: variant.textScale);
        expect(find.text('EQ & FX'), findsOneWidget);
        expect(find.text('Equalizer'), findsOneWidget);
        await setSome(tester);
        expect(tester.takeException(), isNull);
        final isLarge = variant.textScale > 1;
        // 200%: one tile in a row; otherwise two.
        expect(topOf(tester, 'Delay') == topOf(tester, 'Chorus'), !isLarge);
        // A control half under the bar that stays at the top would count as too small.
        tester.state<ScrollableState>(sheetList.first).position.jumpTo(0);
        await tester.pump();
        await expectAccessibleTapTargets(tester);
        await finish(tester);
      });
    }

    testWidgets('landscape: the tiles in 3 columns beside the bar', (tester) async {
      await open(tester, size: const Size(800, 360));
      await setSome(tester);
      expect(tester.takeException(), isNull);
      expect(topOf(tester, 'Delay'), topOf(tester, 'Chorus'));
      expect(topOf(tester, 'Delay'), topOf(tester, 'Flanger'));
      expect(
        tester.getRect(tile('Delay')).left,
        greaterThan(tester.getRect(find.text('Clear')).right),
      );
      await finish(tester);
    });
  });
}
