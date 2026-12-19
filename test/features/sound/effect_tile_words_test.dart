import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/data/playback/speed_pitch_controller.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/data/sound/effects_controller.dart';
import 'package:music_player/features/sound/effects/effect_tile.dart';
import 'package:music_player/features/sound/effects/effects_sheet.dart';
import 'package:music_player/platform/fake_effects_service.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';

/// The general rule of the tiles in "EQ & FX": the amount is never cut, shrunk or broken inside a
/// word, on every tile, with its longest words.
void main() {
  late FakeEffectsService effects;
  late FakeSoundService sound;

  setUpAll(loadAppFonts);
  setUp(() {
    effects = FakeEffectsService();
    sound = FakeSoundService();
  });
  tearDown(() {
    effects.dispose();
    sound.dispose();
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  Future<void> open(WidgetTester tester, Size size, double textScale) async {
    usePhoneWindow(tester, size: size);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedSettingsStoreProvider.overrideWithValue(InMemorySettingsStore()),
          effectsServiceProvider.overrideWithValue(effects),
          soundServiceProvider.overrideWithValue(sound),
          sendSpeedPitchProvider.overrideWithValue((_) async {}),
        ],
        child: themedApp(
          Builder(
            builder: (context) =>
                TextButton(onPressed: () => showEffectsSheet(context), child: const Text('open')),
          ),
          textScale: textScale,
          disableAnimations: true,
        ),
      ),
    );
    await settle(tester);
    await tester.tap(find.text('open'));
    await settle(tester);
  }

  Finder tile(SoundEffect effect) => find.byWidgetPredicate(
    (widget) => widget is EffectTile && widget.effect == effect,
    skipOffstage: false,
  );

  void expectWhole(WidgetTester tester, SoundEffect effect, String words) {
    final shown = find.descendant(
      of: tile(effect),
      matching: find.text(words, skipOffstage: false),
      skipOffstage: false,
    );
    expect(shown, findsWidgets, reason: '${effect.name} shows "$words"');
    final tileRect = tester.getRect(tile(effect));
    final icon = tester.getRect(
      find
          .descendant(
            of: tile(effect),
            matching: find.byIcon(AppIcons.tune, skipOffstage: false),
            skipOffstage: false,
          )
          .first,
    );
    for (final element in shown.evaluate()) {
      final text = element.renderObject! as RenderParagraph;
      expect(
        text.getTransformTo(tester.renderObject(tile(effect))).entry(0, 0),
        1,
        reason: '"$words" keeps its size',
      );
      expect(
        text.size.width,
        greaterThanOrEqualTo(text.getMinIntrinsicWidth(double.infinity)),
        reason: '"$words" on ${effect.name} breaks inside a word',
      );
      final rect = text.localToGlobal(Offset.zero) & text.size;
      expect(tileRect.contains(rect.topLeft), isTrue, reason: '"$words" in its tile');
      expect(tileRect.contains(rect.bottomRight), isTrue, reason: '"$words" in its tile');
      expect(rect.overlaps(icon), isFalse, reason: '"$words" clear of the settings icon');
    }
  }

  const percents = [
    SoundEffect.reverb,
    SoundEffect.delay,
    SoundEffect.chorus,
    SoundEffect.flanger,
    SoundEffect.phaser,
    SoundEffect.eightD,
    SoundEffect.lofi,
    SoundEffect.compressor,
    SoundEffect.lowerVocals,
  ];
  const full = SoundEffects(
    isOn: true,
    reverb: 100,
    delay: 100,
    chorus: 100,
    flanger: 100,
    phaser: 100,
    eightD: 100,
    lofi: 100,
    compressor: 100,
    lowerVocals: 100,
    stereoWidth: -100,
    filter: 70,
    settings: {EffectSetting.filterType: 2},
  );

  for (final size in const [
    Size(320, 640),
    Size(360, 640),
    Size(412, 915),
    Size(667, 375),
    Size(780, 360),
    Size(844, 390),
    Size(915, 412),
  ]) {
    for (final textScale in [1.0, 1.15, 1.3, 1.5, 2.0]) {
      testWidgets('${size.width.round()} × ${size.height.round()}, ${(textScale * 100).round()}% '
          'text: every tile\'s longest amount is whole', (tester) async {
        await open(tester, size, textScale);
        for (final effect in SoundEffect.shownInSheet) {
          expectWhole(tester, effect, effect == SoundEffect.stereoWidth ? 'Original' : 'Off');
        }
        await tester.pumpWidget(const SizedBox());
        effects.effects = full;
        await open(tester, size, textScale);
        for (final effect in percents) {
          expectWhole(tester, effect, '100%');
        }
        expectWhole(tester, SoundEffect.stereoWidth, '100% narrower');
        expectWhole(tester, SoundEffect.filter, '240 Hz–3.1 kHz');
        await tester.pumpWidget(const SizedBox());
        effects.effects = const SoundEffects(isOn: true, stereoWidth: 40, filter: 5);
        await open(tester, size, textScale);
        expectWhole(tester, SoundEffect.stereoWidth, '40% wider');
        expectWhole(tester, SoundEffect.filter, 'Below 16 kHz');
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }

  for (final (size, columns) in const [
    (Size(360, 800), 2),
    (Size(412, 915), 2),
    (Size(667, 375), 2),
    (Size(780, 360), 3),
    (Size(844, 390), 3),
    (Size(915, 412), 3),
  ]) {
    testWidgets('${size.width.round()} wide: $columns tiles in a row at normal text size', (
      tester,
    ) async {
      await open(tester, size, 1);
      final top = tester.getRect(tile(SoundEffect.delay)).top;
      final inRow = SoundEffect.shownInSheet.where(
        (effect) => tester.getRect(tile(effect)).top == top,
      );
      expect(inRow, hasLength(columns));
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('no tile changes its size while Filter is dragged from Off to the end', (
    tester,
  ) async {
    await open(tester, const Size(780, 360), 1);
    await tester.ensureVisible(tile(SoundEffect.filter));
    await tester.pump();
    final before = tester.getRect(tile(SoundEffect.filter));
    final finger = await tester.startGesture(before.centerLeft + const Offset(2, 0));
    for (var x = 10.0; x <= before.width; x += 10) {
      await finger.moveTo(before.centerLeft + Offset(x, 0));
      await tester.pump();
      expect(tester.getRect(tile(SoundEffect.filter)), before);
    }
    await finger.up();
    await settle(tester);
    expect(effects.effects.filter, greaterThan(90));
    await tester.pumpWidget(const SizedBox());
  });
}
