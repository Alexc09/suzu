import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/playback/speed_pitch_controller.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/data/sound/effects_controller.dart';
import 'package:music_player/data/sound/own_sounds.dart';
import 'package:music_player/features/sound/effects/chip_face.dart';
import 'package:music_player/features/sound/effects/effects_heading.dart';
import 'package:music_player/features/sound/effects/effects_sheet.dart';
import 'package:music_player/features/sound/effects/quiet_button.dart';
import 'package:music_player/platform/fake_effects_service.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';

/// "EQ & FX" at 200% text: no letter is cut, and none touches what is below it.
void main() {
  setUpAll(loadAppFonts);

  testWidgets('a button that is off has pale letters, and no layer that could cut them', (
    tester,
  ) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      themedApp(
        Center(
          child: QuietButton.inBar(
            label: 'Save',
            semanticLabel: 'Saved as Gym',
            isEnabled: false,
            onTap: () {},
          ),
        ),
        textScale: largeTextScale,
      ),
    );
    final words = find.text('Save');
    final layers = find.ancestor(of: words, matching: find.byType(Opacity));
    expect(tester.widgetList<Opacity>(layers).where((layer) => layer.opacity < 1), isEmpty);
    expect(tester.widget<Text>(words).style!.color!.a, closeTo(0.45, 0.01));
    expectTextWhole(tester, words, within: find.byType(QuietButton));
  });

  for (final hasOwn in [false, true]) {
    testWidgets('sideways on a small phone, the headings stay clear of the chips '
        '(${hasOwn ? 'with' : 'without'} own sounds)', (tester) async {
      final service = FakeEffectsService();
      final sound = FakeSoundService();
      final container = ProviderContainer(
        overrides: [
          sharedSettingsStoreProvider.overrideWithValue(InMemorySettingsStore()),
          effectsServiceProvider.overrideWithValue(service),
          soundServiceProvider.overrideWithValue(sound),
          sendSpeedPitchProvider.overrideWithValue((_) async {}),
        ],
      );
      addTearDown(() {
        container.dispose();
        service.dispose();
        sound.dispose();
      });
      usePhoneWindow(tester, size: const Size(640, 360));
      if (hasOwn) {
        container.read(effectsProvider.notifier).setAmount(SoundEffect.delay, 30);
        container.read(ownSoundActionsProvider).saveNew('Gym');
      }
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: themedApp(
            Builder(
              builder: (context) =>
                  TextButton(onPressed: () => showEffectsSheet(context), child: const Text('open')),
            ),
            textScale: largeTextScale,
          ),
        ),
      );
      await tester.tap(find.text('open'));
      for (var i = 0; i < 3; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 400));
      }
      for (final (heading, firstChip) in [
        if (hasOwn) ('Your sounds', 'Gym'),
        ('Ready-made', 'Slowed + reverb'),
      ]) {
        final words = find.descendant(
          of: find.byType(EffectsHeading),
          matching: find.text(heading),
        );
        final chip = find.ancestor(of: find.text(firstChip), matching: find.byType(ChipFace));
        final box = find.descendant(of: chip, matching: find.byType(Container));
        expect(
          tester.getRect(box).top - _lettersBottom(tester, words),
          greaterThanOrEqualTo(2),
          reason: heading,
        );
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 6));
    });
  }

  for (final (scale, isStacked) in [(1.29, false), (1.3, true), (2.0, true)]) {
    testWidgets('Reverb’s kinds at text x$scale on a 320 dp phone: '
        '${isStacked ? 'one under the other, no word broken' : 'side by side'}', (tester) async {
      final service = FakeEffectsService();
      final sound = FakeSoundService();
      final container = ProviderContainer(
        overrides: [
          sharedSettingsStoreProvider.overrideWithValue(InMemorySettingsStore()),
          effectsServiceProvider.overrideWithValue(service),
          soundServiceProvider.overrideWithValue(sound),
        ],
      );
      addTearDown(() {
        container.dispose();
        service.dispose();
        sound.dispose();
      });
      usePhoneWindow(tester, size: const Size(320, 700));
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: themedApp(
            Builder(
              builder: (context) =>
                  TextButton(onPressed: () => showEffectsSheet(context), child: const Text('open')),
            ),
            textScale: scale,
            disableAnimations: true,
          ),
        ),
      );
      await tester.tap(find.text('open'));
      for (var i = 0; i < 3; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 400));
      }
      Finder touchArea(String kind) =>
          find.ancestor(of: find.text(kind), matching: find.byType(InkWell)).first;
      await tester.ensureVisible(find.text('Hall', skipOffstage: false));
      await tester.pumpAndSettle();
      final areas = [
        for (final kind in ['Small room', 'Stage', 'Hall']) tester.getRect(touchArea(kind)),
      ];
      for (final (i, area) in areas.indexed) {
        expect(area.height, greaterThanOrEqualTo(48));
        if (i == 0) continue;
        expect(area.top, isStacked ? areas[i - 1].bottom : areas[i - 1].top);
      }
      if (isStacked) {
        final words = tester.renderObject<RenderParagraph>(find.text('Small room'));
        expect(words.size.width, greaterThanOrEqualTo(words.getMaxIntrinsicWidth(double.infinity)));
      }
      await tester.tap(touchArea('Hall'));
      await tester.pumpAndSettle();
      expect(container.read(effectsProvider).effects.room, ReverbRoom.hall);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 6));
    });
  }
}

/// How far down the letters can reach. The heading's line is only as high as the font size, so a "y"
/// goes below it: the font's own depth below the baseline counts, not the line's box.
double _lettersBottom(WidgetTester tester, Finder words) {
  final paragraph = tester.renderObject<RenderParagraph>(words);
  LineMetrics lastLineIn(TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: paragraph.text.toPlainText(), style: style),
      textDirection: TextDirection.ltr,
      textScaler: paragraph.textScaler,
    )..layout(maxWidth: paragraph.size.width);
    final line = painter.computeLineMetrics().last;
    painter.dispose();
    return line;
  }

  final style = tester.widget<Text>(words).style!;
  final ownHeight = TextStyle(
    fontFamily: style.fontFamily,
    fontSize: style.fontSize,
    fontWeight: style.fontWeight,
    letterSpacing: style.letterSpacing,
  );
  final bottom = lastLineIn(style).baseline + lastLineIn(ownHeight).descent;
  return paragraph.localToGlobal(Offset(0, bottom)).dy;
}
