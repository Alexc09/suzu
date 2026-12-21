import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/playback/speed_pitch_controller.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/data/sound/effects_controller.dart';
import 'package:music_player/data/sound/own_sounds.dart';
import 'package:music_player/features/sound/effects/add_sound_chip.dart';
import 'package:music_player/features/sound/effects/effects_bar.dart';
import 'package:music_player/features/sound/effects/effects_sheet.dart';
import 'package:music_player/features/sound/effects/form_box.dart';
import 'package:music_player/features/sound/effects/quiet_button.dart';
import 'package:music_player/features/sound/effects/sound_name_field.dart';
import 'package:music_player/platform/fake_effects_service.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';

/// "EQ & FX" while the keyboard is open for the name of a sound: the sheet has scrolled so that the
/// field and the form's buttons are both in sight, and then leaves the scrolling to the user.
void main() {
  late FakeEffectsService service;
  late FakeSoundService sound;
  late ProviderContainer container;

  /// An S23 and its keyboard.
  const phone = Size(411, 891);
  const keyboard = 337.0;

  setUpAll(loadAppFonts);
  setUp(() {
    service = FakeEffectsService();
    sound = FakeSoundService();
    container = ProviderContainer(
      overrides: [
        sharedSettingsStoreProvider.overrideWithValue(InMemorySettingsStore()),
        effectsServiceProvider.overrideWithValue(service),
        soundServiceProvider.overrideWithValue(sound),
        sendSpeedPitchProvider.overrideWithValue((_) async {}),
      ],
    );
  });
  tearDown(() {
    container.dispose();
    service.dispose();
    sound.dispose();
  });

  EffectsController effects() => container.read(effectsProvider.notifier);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  Future<void> open(WidgetTester tester, {Size size = phone, double textScale = 1}) async {
    usePhoneWindow(tester, size: size);
    addTearDown(() => tester.pumpWidget(const SizedBox()));
    container.read(effectsProvider);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: themedApp(
          Builder(
            builder: (context) =>
                TextButton(onPressed: () => showEffectsSheet(context), child: const Text('open')),
          ),
          textScale: textScale,
        ),
      ),
    );
    await settle(tester);
    await tester.tap(find.text('open'));
    await settle(tester);
  }

  /// Slides in over some frames, as on a phone.
  Future<void> showKeyboard(WidgetTester tester, {double height = keyboard}) async {
    const frames = 12;
    for (var frame = 1; frame <= frames; frame++) {
      tester.view.viewInsets = FakeViewPadding(
        bottom: height * frame / frames * tester.view.devicePixelRatio,
      );
      await tester.pump(const Duration(milliseconds: 16));
    }
    await settle(tester);
  }

  /// Lets the message's timer end.
  Future<void> finish(WidgetTester tester) async {
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    if (finder.hitTestable().evaluate().isEmpty) {
      await tester.ensureVisible(finder);
      await tester.pump();
    }
    await tester.tap(finder);
    await settle(tester);
  }

  final nameField = find.byType(SoundNameField);
  final textField = find.byType(TextField);
  final buttons = find.descendant(of: find.byType(FormBox), matching: find.byType(QuietButton));
  Finder inForm(String text) =>
      find.descendant(of: find.byType(FormBox), matching: find.text(text));

  ScrollPosition scrollOf(WidgetTester tester) => Scrollable.of(tester.element(nameField)).position;

  /// What shows of the sheet's content: below a bar that stays, above the keyboard.
  Rect contentInSight(WidgetTester tester) {
    final viewport = RenderAbstractViewport.of(tester.renderObject(nameField)) as RenderBox;
    final all = viewport.localToGlobal(Offset.zero) & viewport.size;
    final bar = find.descendant(
      of: find.byType(PinnedHeaderSliver),
      matching: find.byType(EffectsBar),
    );
    if (bar.evaluate().isEmpty) return all;
    return Rect.fromLTRB(all.left, tester.getRect(bar).bottom, all.right, all.bottom);
  }

  void expectInSight(WidgetTester tester, Finder finder) {
    final sight = contentInSight(tester);
    for (var i = 0; i < finder.evaluate().length; i++) {
      final place = tester.getRect(finder.at(i));
      expect(place.top, greaterThanOrEqualTo(sight.top));
      expect(place.bottom, lessThanOrEqualTo(sight.bottom));
    }
  }

  void expectFieldAndButtonsInSight(WidgetTester tester) {
    expect(buttons, findsNWidgets(2));
    expectInSight(tester, nameField);
    expectInSight(tester, buttons);
  }

  testWidgets('Add your own sound: typing and the red lines move nothing', (tester) async {
    await open(tester);
    await tap(tester, find.byType(AddSoundChip));
    await showKeyboard(tester);
    expectFieldAndButtonsInSight(tester);
    final scrolled = scrollOf(tester).pixels;
    for (final name in ['G', 'Gy', 'Nightcore', '']) {
      await tester.enterText(textField, name);
      await settle(tester);
      expect(scrollOf(tester).pixels, scrolled, reason: 'typed "$name"');
      expectFieldAndButtonsInSight(tester);
    }
    await tester.enterText(textField, 'Gym');
    await settle(tester);
    await tester.tap(inForm('Save'));
    await settle(tester);
    expectInSight(tester, inForm('Set a speed, a pitch or an effect first.'));
    expectFieldAndButtonsInSight(tester);
    await tester.tap(inForm('Cancel'));
    await settle(tester);
    expect(nameField, findsNothing);
    await finish(tester);
  });

  testWidgets('a copy with a few lines in "In this sound"', (tester) async {
    await open(tester);
    await tap(tester, find.text('Slowed + reverb'));
    await tap(tester, find.text('Copy'));
    await showKeyboard(tester);
    expectFieldAndButtonsInSight(tester);
    await tester.tap(inForm('Save copy'));
    await settle(tester);
    expect(container.read(ownSoundsProvider).all, hasLength(1));
    await finish(tester);
  });

  testWidgets('the form stays above the keyboard on every frame of its slide', (tester) async {
    await open(tester);
    await tap(tester, find.text('Slowed + reverb'));
    await tap(tester, find.text('Copy'));
    const frames = 12;
    for (var frame = 1; frame <= frames; frame++) {
      tester.view.viewInsets = FakeViewPadding(
        bottom: keyboard * frame / frames * tester.view.devicePixelRatio,
      );
      await tester.pump(const Duration(milliseconds: 16));
      final sight = contentInSight(tester);
      expect(
        tester.getRect(buttons.last).bottom,
        lessThanOrEqualTo(sight.bottom),
        reason: 'frame $frame',
      );
    }
    await settle(tester);
    expectFieldAndButtonsInSight(tester);
    await finish(tester);
  });

  testWidgets('Rename, also of the next sound while the keyboard is open', (tester) async {
    await open(tester);
    for (var i = 1; i <= 6; i++) {
      effects()
        ..clear()
        ..setAmount(SoundEffect.delay, 30);
      container.read(ownSoundActionsProvider).saveNew('Sound $i');
    }
    effects().clear();
    await settle(tester);
    final semantics = tester.ensureSemantics();
    await tap(tester, find.text('Edit'));
    await tap(tester, find.bySemanticsLabel('Rename “Sound 4”'));
    await showKeyboard(tester);
    expectFieldAndButtonsInSight(tester);
    await tap(tester, find.bySemanticsLabel('Rename “Sound 2”'));
    expect(tester.widget<TextField>(textField).controller!.text, 'Sound 2');
    expectFieldAndButtonsInSight(tester);
    semantics.dispose();
    await finish(tester);
  });

  /// Android's Back: the field keeps the focus.
  Future<void> closeKeyboard(WidgetTester tester) async {
    tester.testTextInput.hide();
    tester.view.viewInsets = FakeViewPadding.zero;
    await settle(tester);
    expect(tester.widget<TextField>(textField).focusNode!.hasFocus, isTrue);
  }

  testWidgets(
    'after Back closed the keyboard, Save in the bar opens it again from down the sheet',
    (tester) async {
      await open(tester);
      await tap(tester, find.byType(AddSoundChip));
      effects().setAmount(SoundEffect.delay, 30);
      await showKeyboard(tester);
      await closeKeyboard(tester);
      scrollOf(tester).jumpTo(scrollOf(tester).maxScrollExtent);
      await settle(tester);
      expect(textField.hitTestable(), findsNothing);
      await tester.tap(find.descendant(of: find.byType(EffectsBar), matching: find.text('Save')));
      await settle(tester);
      expect(tester.testTextInput.isVisible, isTrue);
      await showKeyboard(tester);
      expectInSight(tester, nameField);
      final name = tester.widget<TextField>(textField).controller!;
      expect(name.selection, TextSelection(baseOffset: 0, extentOffset: name.text.length));
      await finish(tester);
    },
  );

  testWidgets('a refused name opens a closed keyboard again, and leaves an open one alone', (
    tester,
  ) async {
    await open(tester);
    effects().setAmount(SoundEffect.delay, 30);
    container.read(ownSoundActionsProvider).saveNew('Gym');
    effects().clear();
    await settle(tester);
    final semantics = tester.ensureSemantics();
    await tap(tester, find.text('Edit'));
    await tap(tester, find.bySemanticsLabel('Rename “Gym”'));
    semantics.dispose();
    await showKeyboard(tester);
    await tester.enterText(textField, 'Nightcore');
    await settle(tester);
    final scrolled = scrollOf(tester).pixels;
    tester.testTextInput.log.clear();
    await tester.tap(inForm('Rename'));
    await settle(tester);
    expect(scrollOf(tester).pixels, scrolled);
    final asked = tester.testTextInput.log.map((call) => call.method);
    expect(asked, isNot(contains('TextInput.hide')));
    expect(asked, isNot(contains('TextInput.setClient')), reason: 'a new connection can flicker');
    await closeKeyboard(tester);
    await tap(tester, inForm('Rename'));
    expect(tester.testTextInput.isVisible, isTrue);
    await showKeyboard(tester);
    expectFieldAndButtonsInSight(tester);
    await finish(tester);
  });

  testWidgets('the user scrolls with the keyboard open, and a letter does not scroll back', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, find.byType(AddSoundChip));
    await showKeyboard(tester);
    final scrolled = scrollOf(tester).pixels;
    await tester.drag(inForm('In this sound'), const Offset(0, 40));
    await settle(tester);
    final byHand = scrollOf(tester).pixels;
    expect(byHand, lessThan(scrolled));
    await tester.enterText(textField, 'Party');
    await settle(tester);
    expect(scrollOf(tester).pixels, byHand);
    await finish(tester);
  });

  const tooLow = [
    (name: 'many lines', size: phone, keyboard: keyboard, textScale: 1.0),
    (name: 'sideways', size: Size(891, 411), keyboard: 210.0, textScale: 1.0),
    (name: '200% text', size: phone, keyboard: keyboard, textScale: largeTextScale),
  ];
  for (final (:name, :size, keyboard: height, :textScale) in tooLow) {
    testWidgets('$name: without room for both, the field and the line below it stay in sight', (
      tester,
    ) async {
      await open(tester, size: size, textScale: textScale);
      for (final effect in SoundEffect.shownInSheet) {
        effects().setAmount(effect, 30);
      }
      await settle(tester);
      await tap(tester, find.descendant(of: find.byType(EffectsBar), matching: find.text('Save')));
      await showKeyboard(tester, height: height);
      final form = tester.getRect(find.byType(FormBox));
      final fromFieldDown = form.bottom - tester.getRect(nameField).top;
      expect(fromFieldDown, greaterThan(contentInSight(tester).height), reason: 'no room for both');
      expectInSight(tester, nameField);
      final scrolled = scrollOf(tester).pixels;
      await tester.enterText(textField, 'Nightcore');
      await settle(tester);
      expectInSight(tester, nameField);
      expect(scrollOf(tester).pixels, scrolled);
      await finish(tester);
    });
  }
}
