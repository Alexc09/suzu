import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/widgets/row_highlight.dart';
import 'package:music_player/data/sound/effects_controller.dart';
import 'package:music_player/data/sound/own_sounds.dart';
import 'package:music_player/features/home/home_page.dart';
import 'package:music_player/features/queue/queue_page.dart';
import 'package:music_player/features/queue/queue_view_model.dart';
import 'package:music_player/features/sound/effects/effect_settings_panel.dart';
import 'package:music_player/features/sound/effects/effects_sheet.dart';
import 'package:music_player/features/sound/effects/open_effect_settings.dart';
import 'package:music_player/features/sound/effects/own_sounds_view.dart';
import 'package:music_player/features/sound/sound_page.dart';
import 'package:music_player/features/sound/sound_view_model.dart';

import '../../core/ui_test_kit.dart';
import 'layout_test_kit.dart';

/// The queue, a song's menu, EQ & FX and the equalizer hold their words in every language, at normal
/// and at large text.
void main() {
  setUpAll(loadAppFonts);

  testWidgets('Queue', (tester) async {
    final app = await pumpLayoutApp(tester);
    await app.player.skipToIndex(6);
    unawaited(Navigator.of(_home(tester), rootNavigator: true).push(QueuePage.route()));
    await settleLayout(tester);
    final faults = await layoutFaultsOf(tester, 'Queue');
    containerOf(tester).read(queueViewModelProvider.notifier).toggleHistory();
    await settleLayout(tester);
    expectNoLayoutFaults(faults..addAll(await layoutFaultsOf(tester, 'Queue history')));
  });

  testWidgets('Song menu', (tester) async {
    await pumpLayoutApp(tester);
    unawaited(Navigator.of(_home(tester), rootNavigator: true).push(QueuePage.route()));
    await settleLayout(tester);
    final more = find.descendant(of: find.byType(QueuePage), matching: find.byType(RowMoreButton));
    await expectLayoutHolds(
      tester,
      'Song menu',
      before: () async {
        // Scrolling the page closes the menu by itself.
        if (find.byIcon(AppIcons.playlistPlay).evaluate().isNotEmpty) {
          Navigator.of(tester.element(find.byType(QueuePage)), rootNavigator: true).pop();
          await settleLayout(tester);
        }
        // In the middle: clear of the title and the mini player.
        await Scrollable.ensureVisible(tester.element(more.first), alignment: 0.5);
        await settleLayout(tester);
        await tapLayout(tester, more.first);
        expect(find.byIcon(AppIcons.playlistPlay), findsWidgets);
      },
    );
  });

  testWidgets('EQ & FX', (tester) async {
    await _openEffects(tester);
    await expectLayoutHolds(tester, 'EQ & FX');
  });

  // Four tests: each effect takes seconds.
  for (var part = 0; part < _effectParts; part++) {
    final effects = [
      for (final (index, effect) in SoundEffect.values.indexed)
        if (index % _effectParts == part) effect,
    ];
    testWidgets('EQ & FX with the settings of ${effects.map((it) => it.name)}', (tester) async {
      await _openEffects(tester);
      final container = containerOf(tester);
      final faults = <String>{};
      for (final effect in effects) {
        container.read(effectsProvider.notifier).setAmount(effect, 30);
        container.read(openEffectSettingsProvider.notifier).toggle(effect);
        await settleLayout(tester);
        expect(find.byType(EffectSettingsPanel), findsOneWidget);
        faults.addAll(await layoutFaultsOf(tester, 'EQ & FX ${effect.name}'));
      }
      expectNoLayoutFaults(faults);
    });
  }

  for (final (name, show) in <(String, void Function(OwnSoundsViewModel view))>[
    ('Save step', (view) => view.toggleSaving()),
    ('Edit own sounds', (view) => view.toggleEditing()),
  ]) {
    testWidgets(name, (tester) async {
      await pumpLayoutApp(tester);
      final container = containerOf(tester);
      container.read(effectsProvider.notifier).setAmount(SoundEffect.reverb, 30);
      container.read(ownSoundActionsProvider).saveNew('Made-up sound');
      container.read(effectsProvider.notifier).setAmount(SoundEffect.delay, 40);
      unawaited(showEffectsSheet(_home(tester)));
      await settleLayout(tester);
      show(container.read(ownSoundsViewProvider.notifier));
      await settleLayout(tester);
      await expectLayoutHolds(tester, name);
    });
  }

  for (final view in SoundView.values) {
    testWidgets('Equalizer ${view.name}', (tester) async {
      await pumpLayoutApp(tester);
      unawaited(Navigator.of(_home(tester)).push(SoundPage.route()));
      await settleLayout(tester);
      containerOf(tester).read(soundViewModelProvider.notifier)
        ..setView(view)
        ..setLevelling(true);
      await settleLayout(tester);
      await expectLayoutHolds(tester, 'Equalizer ${view.name}');
    });
  }
}

const int _effectParts = 4;

/// EQ & FX over Home, with one effect on and one own sound.
Future<void> _openEffects(WidgetTester tester) async {
  await pumpLayoutApp(tester);
  final container = containerOf(tester);
  container.read(effectsProvider.notifier).setAmount(SoundEffect.reverb, 30);
  container.read(ownSoundActionsProvider).saveNew('Made-up sound');
  unawaited(showEffectsSheet(_home(tester)));
  await settleLayout(tester);
}

BuildContext _home(WidgetTester tester) => tester.element(find.byType(HomePage));
