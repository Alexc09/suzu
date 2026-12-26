import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/app_navigation.dart';
import 'package:music_player/core/widgets/undo_snackbar.dart';
import 'package:music_player/data/sound/effects_controller.dart';
import 'package:music_player/features/now_playing/speed_pitch_sheet.dart';
import 'package:music_player/features/sound/effects/effects_sheet.dart';

import '../core/ui_test_kit.dart';
import 'app_test_kit.dart';

/// In the whole app, on a full phone: where "Couldn’t save" shows for a change that plays on.
void main() {
  final notSaved = find.text('Couldn’t save. Suzu may forget this change when it closes.');
  const messageTime = Duration(seconds: 5);

  setUpAll(loadAppFonts);

  Future<(TestApp, BuildContext, EffectsController)> start(WidgetTester tester) async {
    final app = TestApp(isOnboardingFinished: true);
    await app.pump(tester);
    // The saved effects are read first.
    final container = ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
    final page = container.read(rootNavigatorKeyProvider).currentContext!;
    final effects = container.read(effectsProvider.notifier);
    await app.settle(tester);
    return (app, page, effects);
  }

  Future<void> wait(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  testWidgets('one tap on an effect says so over the sheet, once, and again after a save worked', (
    tester,
  ) async {
    final (app, page, effects) = await start(tester);
    showEffectsSheet(page).ignore();
    await app.settle(tester);
    app.effects.isFull = true;
    effects.toggle(SoundEffect.reverb);
    await wait(tester);
    expect(notSaved.hitTestable(), findsOneWidget);
    expect(app.effects.effects.reverb, isNot(0));

    await tester.pump(messageTime);
    await app.settle(tester);
    expect(notSaved, findsNothing);
    for (var amount = 40; amount <= 80; amount += 5) {
      effects.setAmount(SoundEffect.reverb, amount);
      await wait(tester);
    }
    expect(notSaved, findsNothing, reason: 'still the same run of failures');

    app.effects.isFull = false;
    effects.toggle(SoundEffect.reverb);
    await wait(tester);
    app.effects.isFull = true;
    effects.toggle(SoundEffect.reverb);
    await wait(tester);
    expect(notSaved.hitTestable(), findsOneWidget);
  });

  testWidgets('over Speed and pitch, and on the page once that has closed', (tester) async {
    final (app, page, effects) = await start(tester);
    showSpeedPitchSheet(page).ignore();
    await app.settle(tester);
    app.effects.isFull = true;
    effects.setAmount(SoundEffect.reverb, 20);
    await wait(tester);
    expect(notSaved.hitTestable(), findsOneWidget);
    Navigator.of(tester.element(find.byType(SpeedPitchSheet))).pop();
    await wait(tester);
    await wait(tester);
    expect(find.byType(SpeedPitchSheet), findsNothing);
    expect(notSaved.hitTestable(), findsOneWidget);
    await tester.pump(messageTime);
    await app.settle(tester);
    expect(notSaved, findsNothing);
  });

  for (final isOverSheet in [true, false]) {
    testWidgets('comes after a message with Undo ${isOverSheet ? 'over a sheet' : 'on the page'}', (
      tester,
    ) async {
      final (app, page, effects) = await start(tester);
      if (isOverSheet) {
        effects.setAmount(SoundEffect.reverb, 20);
        await wait(tester);
        showEffectsSheet(page).ignore();
        await app.settle(tester);
        app.effects.isFull = true;
        await tester.tap(find.text('Nightcore'));
      } else {
        app.effects.isFull = true;
        showAppSnackBar(page, message: 'Changed', onUndo: () {});
        effects.setAmount(SoundEffect.reverb, 20);
      }
      await wait(tester);
      expect(find.text('Undo').hitTestable(), findsOneWidget);
      expect(notSaved, findsNothing);
      for (var i = 0; i < 20 && find.text('Undo').evaluate().isNotEmpty; i++) {
        await wait(tester);
      }
      expect(find.text('Undo'), findsNothing);
      await wait(tester);
      expect(notSaved.hitTestable(), findsOneWidget);
      await tester.pump(messageTime);
      await app.settle(tester);
      expect(notSaved, findsNothing);
    });
  }
}
