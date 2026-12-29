import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/glass/glass_switch.dart';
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
import 'package:music_player/features/sound/effects/effects_heading.dart';
import 'package:music_player/features/sound/effects/effects_sheet.dart';
import 'package:music_player/features/sound/effects/ready_made_chips.dart';
import 'package:music_player/features/sound/effects/speed_pitch_sliders.dart';
import 'package:music_player/platform/fake_effects_service.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';

/// The sheet "EQ & FX" (design §1j): tiles by tap and drag, the ready-made chips, the bar (no Clear),
/// the line for a mono song, and the layouts.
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
    'Compressor': SoundEffect.compressor,
    '8D': SoundEffect.eightD,
    'Filter': SoundEffect.filter,
    'Phaser': SoundEffect.phaser,
  };
  Finder tile(String name) => find.byWidgetPredicate(
    (widget) => widget is EffectTile && widget.effect == effectNamed[name],
  );
  Finder chip(String name) =>
      find.descendant(of: find.byType(ReadyMadeChips), matching: find.text(name));
  bool plays(SpeedPitch value, {required double speed, required double pitch}) =>
      value.speed == speed && value.pitchHeard == pitch;

  /// Scrolls the sheet first: the last rows can be out of sight.
  Future<void> tapTile(WidgetTester tester, String name) async {
    await tester.ensureVisible(tile(name));
    await tester.pump();
    await tester.tap(tile(name));
  }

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
      // Eleven tiles scroll at 360 × 800 (design §1j part 1); a tall screen holds them all.
      await open(tester, size: const Size(412, 1600));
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
      await tester.ensureVisible(tile('Delay'));
      await tester.pump();
      final start = position.pixels;
      final before = sheetRect(tester);
      final gesture = await tester.startGesture(tester.getCenter(tile('Delay')));
      for (var i = 0; i < 6; i++) {
        await gesture.moveBy(const Offset(0, -25));
        await tester.pump();
      }
      await gesture.up();
      await settle(tester);
      expect(position.pixels, greaterThan(start));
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
      await tester.tap(find.byType(GlassSwitch).first);
      await settle(tester);
      expect(effects.effects.isOn, isFalse);
      expect(effects.effects.reverb, 40, reason: 'kept for on');
      expect(find.text('Off. You hear the original.'), findsOneWidget);
      expect(plays(sent.last, speed: 1, pitch: 0), isTrue);
      await tester.tap(find.byType(GlassSwitch).first);
      await settle(tester);
      expect(effects.effects.isOn, isTrue);
      expect(plays(sent.last, speed: 0.85, pitch: SpeedPitch.recordPitchOf(0.85)), isTrue);
      await finish(tester);
    });

    testWidgets('the screen reader finds the pinned bar where it is seen, and it keeps its parent '
        'in the tree: the iPhone can lose a part that moves to another', (tester) async {
      final semantics = tester.ensureSemantics();
      await open(tester, size: const Size(402, 640));
      await tester.tap(chip('Slowed + reverb'));
      await settle(tester);
      final position = tester.state<ScrollableState>(sheetList.first).position;
      final bar = find.descendant(
        of: find.byType(EffectsBar),
        matching: find.byType(MergeSemantics),
      );
      List<int> parents() {
        final ids = <int>[];
        for (var part = tester.getSemantics(bar).parent; part != null; part = part.parent) {
          ids.add(part.id);
        }
        return ids;
      }

      Rect told() {
        SemanticsNode? part = tester.getSemantics(bar);
        var place = part.rect;
        for (; part != null; part = part.parent) {
          final transform = part.transform;
          if (transform != null) place = MatrixUtils.transformRect(transform, place);
        }
        final ratio = tester.view.devicePixelRatio;
        return Rect.fromLTRB(
          place.left / ratio,
          place.top / ratio,
          place.right / ratio,
          place.bottom / ratio,
        );
      }

      position.jumpTo(0);
      await settle(tester);
      final before = parents();
      final topBefore = tester.getRect(bar).top;
      for (final scrolled in [position.maxScrollExtent / 2, position.maxScrollExtent]) {
        position.jumpTo(scrolled);
        await settle(tester);
        expect(tester.getRect(bar).top, inExclusiveRange(topBefore - scrolled, topBefore));
        expect(told(), rectMoreOrLessEquals(tester.getRect(bar), epsilon: 0.5));
        expect(parents(), before, reason: 'scrolled $scrolled');
      }
      semantics.dispose();
      await finish(tester);
    });

    testWidgets('the bar has no Clear: the switch pauses the effects', (tester) async {
      await open(tester);
      await tapTile(tester, 'Delay');
      await settle(tester);
      expect(find.text('Clear'), findsNothing);
      expect(find.bySemanticsLabel('Clear all effects'), findsNothing);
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
        ).read(effectsProvider.notifier).pickSound('cathedral');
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
      await open(tester, size: const Size(412, 1600)); // Everything in view.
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
      await tapTile(tester, 'Lower the vocals');
      await tapTile(tester, 'Stereo width');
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
      // Stereo width is in the last row, with Speed and Pitch below it.
      for (final name in ['Stereo width', 'Reverb', 'Lo-fi']) {
        // At the end of the sheet, where its settings open out of sight.
        await Scrollable.ensureVisible(tester.element(tile(name)), alignment: 1);
        await tester.pump();
        final before = position.pixels;
        await tester.tap(control(name));
        await settle(tester);
        final bar = tester.getRect(find.byKey(const GlobalObjectKey(EffectsBar)));
        final view = tester.getRect(sheetList.first);
        expect(tester.getRect(tile(name)).top, greaterThanOrEqualTo(bar.bottom), reason: name);
        if (name == 'Stereo width') expect(position.pixels, greaterThan(before));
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
          final clip = tester.renderObject<RenderSliver>(find.byType(ClipUnderPinned).last);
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
      shown.onChanged!((shown.min + shown.max) / 2);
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

    testWidgets('a ready-made sound\'s knobs show "Set by Cathedral." and no dot; a change to one '
        'un-picks, takes the line away and shows the dot, until it is turned back', (tester) async {
      await open(tester);
      await tester.ensureVisible(chip('Cathedral'));
      await tester.pump();
      await tester.tap(chip('Cathedral'));
      await settle(tester);
      expect(dot('Reverb'), findsNothing);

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

      controllerOf(tester).setSetting(EffectSetting.reverbDecay, 7);
      await settle(tester);
      expect(find.text('Set by Cathedral.'), findsOneWidget);
      expect(dot('Reverb'), findsNothing);
      await finish(tester);
    });

    testWidgets('TalkBack: the control is a button that says whether it is open, and a slider '
        'reads its name and value; a step sends Decay at once', (tester) async {
      final semantics = tester.ensureSemantics();
      await open(tester);
      await tester.ensureVisible(control('Lo-fi'));
      await tester.pump();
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
      // The name is on the slider itself, and only there.
      expect(find.semantics.byLabel('Decay').evaluate().single.value, '1.2 s');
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

    for (final (layout, size) in [
      ('upright', const Size(412, 1600)),
      ('landscape', const Size(800, 360)),
    ]) {
      for (final isMono in [false, true]) {
        testWidgets('$layout, ${isMono ? 'mono' : 'stereo'}: the effects, then Speed and pitch, '
            'then the last line', (tester) async {
          effects.playSong(isMono: isMono);
          await open(tester, size: size);
          Finder heading(String words) => find.widgetWithText(EffectsHeading, words);
          Finder speedPitch(String name) =>
              find.descendant(of: find.byType(SpeedPitchSliders), matching: find.text(name)).first;
          final monoLine = find.textContaining('This song is mono.');
          final lastLine = find.textContaining('Effects stay on for every song');
          final parts = [
            if (layout == 'upright') heading('Ready-made'),
            heading('Effects'),
            tile('Reverb'),
            tile('Stereo width'),
            if (isMono) monoLine,
            heading('Speed and pitch'),
            speedPitch('Speed'),
            speedPitch('Pitch follows speed'),
            lastLine,
          ];
          for (var i = 1; i < parts.length; i++) {
            expect(
              tester.getRect(parts[i]).top,
              greaterThanOrEqualTo(tester.getRect(parts[i - 1]).bottom),
              reason: 'part $i is below the one before it',
            );
          }
          final words = find.descendant(
            of: heading('Speed and pitch'),
            matching: find.byType(Text),
          );
          final endOfEffects = tester.getRect(isMono ? monoLine : tile('Stereo width')).bottom;
          expect(tester.getRect(words).top - endOfEffects, 12 + 8);
          // The block's own space of 8 below it.
          expect(
            tester.getRect(lastLine).top,
            tester.getRect(find.byType(SpeedPitchSliders)).bottom,
          );
          await finish(tester);
        });
      }
    }

    testWidgets('landscape: the tiles in 3 columns beside the bar', (tester) async {
      await open(tester, size: const Size(800, 360));
      await setSome(tester);
      expect(tester.takeException(), isNull);
      expect(topOf(tester, 'Delay'), topOf(tester, 'Chorus'));
      expect(topOf(tester, 'Delay'), topOf(tester, 'Flanger'));
      expect(
        tester.getRect(tile('Delay')).left,
        greaterThan(tester.getRect(find.text('Save')).right),
      );
      await finish(tester);
    });

    testWidgets('landscape on a small phone at 200%: every ready-made chip stays inside its '
        'column, its words on more lines', (tester) async {
      await open(tester, size: const Size(640, 360), textScale: 2);
      expect(tester.takeException(), isNull);
      final column = tester.getRect(find.byType(ReadyMadeChips));
      for (final words
          in find
              .descendant(of: find.byType(ReadyMadeChips), matching: find.byType(Text))
              .evaluate()) {
        final name = (words.widget as Text).data!;
        final chipRect = tester.getRect(
          find.ancestor(of: chip(name), matching: find.byType(InkWell)).first,
        );
        expect(chipRect.right, lessThanOrEqualTo(column.right), reason: name);
        final wordsRect = tester.getRect(chip(name));
        expect(chipRect.contains(wordsRect.topLeft), isTrue, reason: name);
        expect(chipRect.contains(wordsRect.bottomRight), isTrue, reason: name);
      }
      final style = tester.widget<Text>(chip('Slowed + reverb')).style!;
      final height = tester.getSize(chip('Slowed + reverb')).height;
      expect(height, greaterThan(style.fontSize! * 2 * 2), reason: 'two lines');
      await finish(tester);
    });

    testWidgets('landscape: Stereo width, alone in the last row, fills it, and its settings '
        'point at its control', (tester) async {
      await open(tester, size: const Size(800, 360));
      final reverb = tester.getRect(tile('Reverb'));
      final width = tester.getRect(tile('Stereo width'));
      expect((width.left, width.right), (reverb.left, reverb.right));
      expect(topOf(tester, 'Compressor'), topOf(tester, 'Lower the vocals'));
      expect(topOf(tester, 'Stereo width'), greaterThan(topOf(tester, 'Lower the vocals')));
      // The name's row reaches under the control's column, so no name breaks inside a word.
      final name = find.descendant(of: tile('Compressor'), matching: find.text('Compressor')).first;
      final style = tester.widget<Text>(name).style!;
      expect(tester.getSize(name).height, lessThan(style.fontSize! * 2), reason: 'one line');
      final control = find.descendant(
        of: tile('Stereo width'),
        matching: find.byType(EffectSettingsButton),
      );
      await tester.ensureVisible(control);
      await tester.pump();
      await tester.tap(control);
      await settle(tester);
      expect(tester.takeException(), isNull);
      final panel = tester.widget<EffectSettingsPanel>(find.byType(EffectSettingsPanel));
      expect((panel.column, panel.columns), (0, 1));
      await finish(tester);
    });

    testWidgets('portrait: Lower the vocals and Stereo width share the last row', (tester) async {
      await open(tester);
      expect(topOf(tester, 'Lower the vocals'), topOf(tester, 'Stereo width'));
      await finish(tester);
    });
  });

  group('compressor, 8D, filter and phaser (design §1j part 9)', () {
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
    Finder inPanel(String text) => find.descendant(of: panel, matching: find.text(text));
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

    String tileValue(WidgetTester tester, String name) => tester
        .getSemantics(
          find.descendant(
            of: tile(name),
            matching: find.byWidgetPredicate(
              (widget) => widget is Semantics && (widget.properties.slider ?? false),
            ),
          ),
        )
        .getSemanticsData()
        .value;

    testWidgets('eleven tiles in the design\'s order, two in a row, with the new icons', (
      tester,
    ) async {
      await open(tester);
      const rows = [
        ['Delay', 'Chorus'],
        ['Flanger', 'Phaser'],
        ['8D', 'Filter'],
        ['Lo-fi', 'Compressor'],
        ['Lower the vocals', 'Stereo width'],
      ];
      var above = tester.getRect(tile('Reverb')).bottom;
      for (final [start, end] in rows) {
        final first = tester.getRect(tile(start)), second = tester.getRect(tile(end));
        expect(first.top, second.top, reason: '$start and $end share a row');
        expect(first.left, lessThan(second.left), reason: '$start comes first');
        expect(first.top, greaterThan(above), reason: '$start is below the row before');
        above = first.bottom;
      }
      for (final (name, icon) in [
        ('Compressor', AppIcons.compress),
        ('8D', AppIcons.threeSixty),
        ('Filter', AppIcons.filterAlt),
        ('Phaser', AppIcons.waves),
      ]) {
        expect(
          find.descendant(of: tile(name), matching: find.byIcon(icon)),
          findsWidgets,
          reason: name,
        );
      }
      await finish(tester);
    });

    testWidgets('a tap switches each on at its start amount', (tester) async {
      await open(tester);
      for (final name in ['Compressor', '8D', 'Filter', 'Phaser']) {
        // In the middle: the sheet is long enough now that a tile at the top would lie under the bar.
        await Scrollable.ensureVisible(tester.element(tile(name)), alignment: 0.5);
        await tester.pump();
        await tester.tap(tile(name), warnIfMissed: false);
      }
      await settle(tester);
      expect(
        [effects.effects.compressor, effects.effects.eightD, effects.effects.filter],
        [50, 70, 50],
      );
      expect(effects.effects.phaser, 40);
      await finish(tester);
    });

    testWidgets('the Filter tile shows where it cuts, for each type, and reads it out', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await open(tester);
      final controller = controllerOf(tester);
      Finder words(String text) => find.descendant(of: tile('Filter'), matching: find.text(text));
      expect(words('Off'), findsWidgets);
      for (final (type, amount, shown) in [
        (0, 5, 'Below 16 kHz'),
        (0, 50, 'Below 2 kHz'),
        (0, 100, 'Below 200 Hz'),
        (1, 50, 'Above 200 Hz'),
        (1, 100, 'Above 2 kHz'),
        (2, 50, '120 Hz–5.3 kHz'),
        (2, 70, '240 Hz–3.1 kHz'),
        (2, 100, '700 Hz–1.4 kHz'),
      ]) {
        controller.setAmount(SoundEffect.filter, amount);
        controller.setSetting(EffectSetting.filterType, type.toDouble());
        await settle(tester);
        expect(words(shown), findsWidgets, reason: '$type at $amount%');
        expect(
          tileValue(tester, 'Filter'),
          type == 0 ? shown : '$shown, own settings',
          reason: 'Type ${type == 0 ? 'is' : 'is not'} standard',
        );
      }
      // The words sit on the name's row, at its end, on one line.
      final name = tester.getRect(
        find.descendant(of: tile('Filter'), matching: find.text('Filter')).first,
      );
      final value = tester.getRect(words('700 Hz–1.4 kHz').first);
      expect(value.center.dy, moreOrLessEquals(name.center.dy, epsilon: 2));
      expect(value.left, greaterThan(name.right));
      expect(tester.takeException(), isNull);
      semantics.dispose();
      await finish(tester);
    });

    testWidgets('the longest Filter words stay on one line at 360 wide, shrunk at most a little', (
      tester,
    ) async {
      effects.effects = const SoundEffects(
        isOn: true,
        filter: 70,
        settings: {EffectSetting.filterType: 2},
      );
      await open(tester, size: const Size(360, 800));
      await tester.ensureVisible(tile('Filter'));
      await tester.pump();
      final words = find.descendant(of: tile('Filter'), matching: find.text('240 Hz–3.1 kHz'));
      final shown = tester.getRect(words.first);
      final style = tester.widget<Text>(words.first).style!;
      expect(shown.height, lessThan(style.fontSize! * 2), reason: 'one line');
      final painter = TextPainter(
        text: TextSpan(text: '240 Hz–3.1 kHz', style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      expect(shown.width / painter.width, greaterThan(0.85), reason: 'shrunk at most 15%');
      painter.dispose();
      expect(tester.takeException(), isNull);
      await finish(tester);
    });

    // Release pictures: "70%" on 8D and "410 Hz–2.1 kHz" on Filter ran into the settings icon.
    for (final textScale in [1.0, 1.3, 2.0]) {
      testWidgets('at 360 wide and ${(textScale * 100).round()}% text the longest amounts stay '
          'clear of the settings icon', (tester) async {
        const cases = [
          ('Reverb', SoundEffects(isOn: true, reverb: 100), '100%'),
          ('8D', SoundEffects(isOn: true, eightD: 100), '100%'),
          ('Compressor', SoundEffects(isOn: true, compressor: 100), '100%'),
          ('Phaser', SoundEffects(isOn: true, phaser: 100), '100%'),
          ('Stereo width', SoundEffects(isOn: true, stereoWidth: -60), '60% narrower'),
          (
            'Filter',
            SoundEffects(isOn: true, filter: 70, settings: {EffectSetting.filterType: 2}),
            '240 Hz–3.1 kHz',
          ),
          (
            'Filter',
            SoundEffects(isOn: true, filter: 55, settings: {EffectSetting.filterType: 2}),
            '140 Hz–4.6 kHz',
          ),
          ('Filter', SoundEffects(isOn: true, filter: 5), 'Below 16 kHz'),
          (
            'Filter',
            SoundEffects(isOn: true, filter: 100, settings: {EffectSetting.filterType: 1}),
            'Above 2 kHz',
          ),
        ];
        for (final (name, state, words) in cases) {
          effects.effects = state;
          await open(tester, size: const Size(360, 800), textScale: textScale);
          await tester.ensureVisible(tile(name));
          await tester.pump();
          final shown = find.descendant(of: tile(name), matching: find.text(words));
          expect(shown, findsWidgets, reason: name);
          final icon = find.descendant(of: tile(name), matching: find.byIcon(AppIcons.tune));
          final iconRect = tester.getRect(icon.first);
          for (final element in shown.evaluate()) {
            final glyphs = _glyphRect(element.renderObject! as RenderParagraph, words);
            final gap = _gapBetween(glyphs, iconRect);
            expect(
              gap,
              greaterThanOrEqualTo(9),
              reason: '$name "$words" at $glyphs, the icon at $iconRect',
            );
          }
          await finish(tester);
        }
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('each settings panel has the design\'s knobs, words and hints, and none the '
        'screens leave out', (tester) async {
      const tuning = EffectsTuning();
      await open(tester);
      const panels = {
        'Compressor': (
          note:
              'The amount on the tile mixes it with the original. Make-up gain is automatic, so it '
              'stays about as loud.',
          sliders: {
            'Threshold': (EffectSetting.compressorThreshold, '−24 dB', '−60 dB', '0 dB'),
            'Ratio': (EffectSetting.compressorRatio, '4:1', 'Gentle', 'Hard'),
            'Attack': (EffectSetting.compressorAttack, '10 ms', 'Fast', 'Slow'),
            'Release': (EffectSetting.compressorRelease, '150 ms', 'Fast', 'Slow'),
          },
          hints: [
            'Level above which it turns loud parts down, so a lower threshold evens out more of '
                'the song.',
            'How strongly loud parts are turned down. At 4:1, 4 dB over the threshold comes out '
                'as 1 dB.',
            'How fast it turns a loud sound down, so a slower attack lets drum hits through.',
            'How fast it lets go after a loud sound.',
          ],
          words: <String>[],
          absent: ['Listens to', 'Detector'],
        ),
        '8D': (
          note:
              'The amount on the tile sets how far round your head the sound moves. Best with '
              'headphones.',
          sliders: {'Rate': (EffectSetting.eightDRate, '0.15 Hz', 'Slow', 'Fast')},
          hints: [
            'Speed of the turn round your head. At 0.1 Hz, one turn takes 10 s.',
            'Rounds the Rate, so each turn lasts a whole number of bars of the song.',
          ],
          words: ['Sync to beat'],
          absent: ['Depth', 'Beats per turn'],
        ),
        'Filter': (
          note: 'The amount on the tile moves the cutoff: more cuts more away.',
          sliders: {'Resonance': (EffectSetting.filterResonance, '20%', 'Smooth', 'Ringing')},
          hints: [
            'Low-pass cuts the highs, high-pass cuts the lows, band-pass keeps only the middle.',
            'Boosts the frequencies at the cutoff, so the filter sounds sharper.',
          ],
          words: ['Type', 'Low-pass', 'High-pass', 'Band-pass'],
          absent: ['Cutoff'],
        ),
        'Phaser': (
          note: null,
          sliders: {
            'Rate': (EffectSetting.phaserRate, '0.3 Hz', 'Slow', 'Fast'),
            'Depth': (EffectSetting.phaserDepth, '60%', 'Light', 'Deep'),
            'Feedback': (EffectSetting.phaserFeedback, '30%', 'Soft', 'Sharp'),
          },
          hints: [
            'Speed of the sweep.',
            'Range of the sweep.',
            'Feeds the sweep back in, so the swirl rings more.',
            'Number of notches in the sweep, so more stages swirl deeper.',
          ],
          words: ['Stages', '4', '6', '8'],
          absent: ['Spread'],
        ),
      };
      for (final MapEntry(key: effect, value: expected) in panels.entries) {
        await toggle(tester, effect);
        expect(find.text('$effect settings'), findsOneWidget);
        if (expected.note case final note?) expect(inPanel(note), findsOneWidget, reason: effect);
        expect(
          find.descendant(of: panel, matching: find.byType(ValueSlider)),
          findsNWidgets(expected.sliders.length),
          reason: effect,
        );
        for (final MapEntry(key: name, value: (setting, standard, low, high))
            in expected.sliders.entries) {
          final shown = tester.widget<ValueSlider>(slider(name));
          final range = tuning.settingOf(setting);
          expect((shown.min, shown.max), (range.min, range.max), reason: '$effect $name');
          expect(shown.divisions, ((range.max - range.min) / range.step).round());
          expect(shown.markLabel(shown.min), low, reason: '$effect $name low end');
          expect(shown.markLabel(shown.max), high, reason: '$effect $name high end');
          expect(inPanel(standard), findsWidgets, reason: '$effect $name standard');
        }
        for (final hint in expected.hints) {
          expect(inPanel(hint), findsOneWidget, reason: '$effect: $hint');
        }
        for (final word in expected.words) {
          expect(inPanel(word), findsWidgets, reason: '$effect: $word');
        }
        for (final word in expected.absent) {
          expect(inPanel(word), findsNothing, reason: '$effect has no $word');
        }
      }
      await finish(tester);
    });

    testWidgets('the ranges the design gives and their values: Ratio 1.5:1, Release 1 s, '
        '8D Rate 0.05 to 1 Hz', (tester) async {
      await open(tester);
      final controller = controllerOf(tester);
      await toggle(tester, 'Compressor');
      controller.setSetting(EffectSetting.compressorRatio, 1);
      controller.setSetting(EffectSetting.compressorRelease, 1000);
      await settle(tester);
      expect(inPanel('1.5:1'), findsOneWidget);
      expect(inPanel('1 s'), findsWidgets);
      await toggle(tester, '8D');
      final rate = tester.widget<ValueSlider>(slider('Rate'));
      expect((rate.min, rate.max), (0.05, 1.0));
      await finish(tester);
    });

    testWidgets('choices and the sync switch send at once; with Sync on the Rate still shows Hz', (
      tester,
    ) async {
      await open(tester);
      await toggle(tester, 'Filter');
      await tester.tap(inPanel('Band-pass'));
      await settle(tester);
      expect(effects.effects.settings[EffectSetting.filterType], 2);

      await toggle(tester, 'Phaser');
      await tester.tap(inPanel('8'));
      await settle(tester);
      expect(effects.effects.settings[EffectSetting.phaserStages], 8);

      await toggle(tester, '8D');
      await tester.tap(inPanel('Sync to beat'));
      await settle(tester);
      expect(effects.effects.settings[EffectSetting.eightDSync], 1);
      expect(slider('Rate'), findsOneWidget);
      expect(inPanel('0.15 Hz'), findsWidgets);
      await finish(tester);
    });

    testWidgets('a knob the screens leave out, saved by an older version, shows no dot', (
      tester,
    ) async {
      effects.effects = const SoundEffects(
        isOn: true,
        eightD: 70,
        phaser: 40,
        compressor: 50,
        filter: 50,
        settings: {
          EffectSetting.eightDDepth: 30,
          EffectSetting.eightDBeats: 8,
          EffectSetting.phaserSpread: 90,
          EffectSetting.compressorDetector: 0,
          EffectSetting.filterCutoff: 300,
        },
      );
      await open(tester);
      for (final name in ['8D', 'Phaser', 'Compressor', 'Filter']) {
        expect(dot(name), findsNothing, reason: name);
      }
      controllerOf(tester).setSetting(EffectSetting.phaserDepth, 80);
      await settle(tester);
      expect(dot('Phaser'), findsWidgets);
      await toggle(tester, 'Phaser');
      await tester.tap(inPanel('Standard sound'));
      await settle(tester);
      expect(dot('Phaser'), findsNothing);
      expect(effects.effects.phaser, 40, reason: 'Standard sound keeps the amount');
      await finish(tester);
    });

    for (final variant in themeVariants) {
      testWidgets('${variant.name}: the four new panels open without overflow', (tester) async {
        effects.effects = const SoundEffects(
          isOn: true,
          compressor: 50,
          eightD: 70,
          filter: 70,
          phaser: 40,
          settings: {EffectSetting.filterType: 2},
        );
        await open(tester, brightness: variant.brightness, textScale: variant.textScale);
        for (final name in ['Compressor', '8D', 'Filter', 'Phaser']) {
          await toggle(tester, name);
          expect(find.text('$name settings'), findsOneWidget);
          expect(tester.takeException(), isNull, reason: name);
        }
        await finish(tester);
      });
    }
  });
}

/// Where [words] are painted in [paragraph], on the screen; a space where a line breaks counts not.
Rect _glyphRect(RenderParagraph paragraph, String words) {
  Rect? local;
  for (var i = 0; i < words.length; i++) {
    if (words[i] == ' ') continue;
    final selection = TextSelection(baseOffset: i, extentOffset: i + 1);
    for (final box in paragraph.getBoxesForSelection(selection)) {
      local = local?.expandToInclude(box.toRect()) ?? box.toRect();
    }
  }
  return MatrixUtils.transformRect(paragraph.getTransformTo(null), local!);
}

/// The room between two boxes: across where their rows overlap, else up or down.
double _gapBetween(Rect a, Rect b) {
  final across = math.max(b.left - a.right, a.left - b.right);
  final down = math.max(b.top - a.bottom, a.top - b.bottom);
  return math.max(across, down);
}
