import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/playback/speed_pitch_controller.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/data/sound/effects_controller.dart';
import 'package:music_player/features/sound/effects/effect_tile.dart';
import 'package:music_player/features/sound/effects/effects_sheet.dart';
import 'package:music_player/features/sound/effects/ready_made_chips.dart';
import 'package:music_player/platform/fake_effects_service.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';

/// The sheet "EQ & FX" (design §1j): tiles by tap and drag, the ready-made chips, the bar, Clear with
/// Undo after the sheet closed, the mono notes, and the layouts.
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
  bool plays(SpeedPitch value, {required double speed, required int pitch}) =>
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
      expect(effects.effects.reverb, 35);
      expect(effects.effects.room, ReverbRoom.hall);
      expect(plays(sent.last, speed: 0.85, pitch: -3), isTrue);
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
      expect(effects.effects.reverb, 35, reason: 'kept for on');
      expect(find.text('Off. You hear the original.'), findsOneWidget);
      expect(plays(sent.last, speed: 1, pitch: 0), isTrue);
      await tester.tap(find.text('Effects'));
      await settle(tester);
      expect(effects.effects.isOn, isTrue);
      expect(plays(sent.last, speed: 0.85, pitch: -3), isTrue);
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

  group('mono song', () {
    testWidgets('notes only for the set effects that do little on it', (tester) async {
      await open(tester);
      await tester.tap(tile('Lower the vocals'));
      await tester.tap(tile('Stereo width'));
      await settle(tester);
      expect(find.textContaining('This song is mono'), findsNothing, reason: 'a stereo song');
      effects.playSong(isMono: true);
      await settle(tester);
      expect(
        find.textContaining('This song is mono, so this works only a little.'),
        findsOneWidget,
      );
      expect(find.textContaining('you won’t hear a difference'), findsOneWidget);
      await tester.tap(tile('Stereo width'));
      await settle(tester);
      expect(find.textContaining('you won’t hear a difference'), findsNothing);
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
