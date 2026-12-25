import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/playback/speed_pitch_controller.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/data/sound/effects_controller.dart';
import 'package:music_player/data/sound/own_sounds.dart';
import 'package:music_player/core/glass/glass_switch.dart';
import 'package:music_player/features/sound/effects/add_sound_chip.dart';
import 'package:music_player/features/sound/effects/effects_bar.dart';
import 'package:music_player/features/sound/effects/effects_sheet.dart';
import 'package:music_player/features/sound/effects/effect_tile.dart';
import 'package:music_player/features/sound/effects/quiet_button.dart';
import 'package:music_player/features/sound/effects/ready_made_chips.dart';
import 'package:music_player/features/sound/effects/save_step.dart';
import 'package:music_player/features/sound/effects/speed_pitch_sliders.dart';
import 'package:music_player/features/sound/effects/your_sounds.dart';
import 'package:music_player/platform/fake_effects_service.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/double_tap.dart';
import '../../core/ui_test_kit.dart';

/// Refuses writes while [isFull], as `settings.json` on a full phone.
class _FullStore extends InMemorySettingsStore {
  bool isFull = false;

  @override
  Future<void> write(Map<String, Object?> settings) async {
    if (isFull) throw const FileSystemException('writeFrom failed', 'settings.json');
    await super.write(settings);
  }
}

/// The user's own sounds in the sheet "EQ & FX": the button in the bar, the chips, the save step, and
/// the list behind Edit, each with its Undo.
void main() {
  late FakeEffectsService service;
  late FakeSoundService sound;
  late ProviderContainer container;
  late _FullStore settings;

  setUpAll(loadAppFonts);
  setUp(() {
    settings = _FullStore();
    service = FakeEffectsService();
    sound = FakeSoundService();
    container = ProviderContainer(
      overrides: [
        sharedSettingsStoreProvider.overrideWithValue(settings),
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
  EffectsState state() => container.read(effectsProvider);
  OwnSounds own() => container.read(ownSoundsProvider);
  List<String> names() => [for (final sound in own().all) sound.name];
  OwnSound named(String name) => own().all.firstWhere((sound) => sound.name == name);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  /// Saves "Late drive" and then "Gym" (Speed 1.1×, Compressor with its ratio, Stereo width), and
  /// [more] sounds before them.
  void saveSounds({int more = 0}) {
    final actions = container.read(ownSoundActionsProvider);
    for (var i = more; i > 0; i--) {
      effects()
        ..clear()
        ..setAmount(SoundEffect.delay, 30);
      // 30 characters.
      actions.saveNew('A name of thirty characters ${'$i'.padLeft(2, '0')}');
    }
    effects()
      ..clear()
      ..setAmount(SoundEffect.reverb, 30);
    actions.saveNew('Late drive');
    effects()
      ..clear()
      ..setAmount(SoundEffect.compressor, 60)
      ..setSetting(EffectSetting.compressorRatio, 8)
      ..setAmount(SoundEffect.stereoWidth, 30)
      ..setSoundSpeed(1.1)
      ..setSoundPitchFollowsSpeed(isOn: false);
    actions.saveNew('Gym');
    effects().clear();
  }

  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(360, 800),
    Brightness brightness = Brightness.light,
    double textScale = 1,
    bool hasSounds = true,
    int more = 0,
  }) async {
    usePhoneWindow(tester, size: size);
    addTearDown(() => tester.pumpWidget(const SizedBox()));
    container.read(effectsProvider);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: themedApp(
          Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () => showEffectsSheet(context),
                child: const Text('open'),
              ),
            ),
          ),
          brightness: brightness,
          textScale: textScale,
          disableAnimations: true,
        ),
      ),
    );
    await settle(tester);
    if (hasSounds) saveSounds(more: more);
    await tester.tap(find.text('open'));
    await settle(tester);
  }

  /// Lets the message's timer end.
  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
  }

  Finder inBar(String text) =>
      find.descendant(of: find.byType(EffectsBar), matching: find.text(text));
  Finder inStep(String text) =>
      find.descendant(of: find.byType(SaveStep), matching: find.text(text));
  Finder ownChip(String name) =>
      find.descendant(of: find.byType(YourSounds), matching: find.text(name));
  Finder readyMade(String name) =>
      find.descendant(of: find.byType(ReadyMadeChips), matching: find.text(name));
  final field = find.byType(TextField);

  Future<void> tap(WidgetTester tester, Finder finder) async {
    if (finder.hitTestable().evaluate().isEmpty) {
      await tester.ensureVisible(finder);
      await tester.pump();
    }
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> closeSheet(WidgetTester tester) async {
    Navigator.of(tester.element(find.byType(EffectsSheet))).pop();
    await settle(tester);
    expect(find.byType(EffectsSheet), findsNothing);
  }

  String typed(WidgetTester tester) => tester.widget<TextField>(field).controller!.text;

  Matcher button({required bool isEnabled, required String label, bool isOpen = false}) =>
      isSemantics(
        isButton: true,
        hasEnabledState: true,
        isEnabled: isEnabled,
        label: label,
        hasExpandedState: true,
        isExpanded: isOpen,
      );

  group('the button in the bar', () {
    testWidgets('Copy, Save and the greyed Save, and it closes what it opened', (tester) async {
      await open(tester);
      final semantics = tester.ensureSemantics();
      await tap(tester, readyMade('Slowed + reverb'));
      expect(
        tester.getSemantics(inBar('Copy')),
        button(isEnabled: true, label: 'Copy Slowed + reverb as your own sound'),
      );
      effects().setAmount(SoundEffect.delay, 30);
      await settle(tester);
      expect(
        tester.getSemantics(inBar('Save')),
        button(isEnabled: true, label: 'Save as your own sound'),
      );
      await tap(tester, inBar('Save'));
      expect(find.byType(SaveStep), findsOneWidget);
      expect(
        tester.getSemantics(inBar('Save')),
        button(isEnabled: true, label: 'Save as your own sound', isOpen: true),
      );
      await tap(tester, inBar('Save'));
      expect(find.byType(SaveStep), findsNothing);
      effects().pickSound(named('Gym').id);
      await settle(tester);
      expect(tester.getSemantics(inBar('Save')), button(isEnabled: false, label: 'Saved as Gym'));
      await tap(tester, inBar('Save'));
      expect(find.byType(SaveStep), findsNothing);
      semantics.dispose();
      await finish(tester);
    });

    testWidgets('its place never changes, and the bar stays 72 high', (tester) async {
      await open(tester);
      await tap(tester, readyMade('Slowed + reverb'));
      final button = find.descendant(
        of: find.byType(EffectsBar),
        matching: find.byType(QuietButton),
      );
      // Its end: Copy and Save differ a little in width.
      final end = tester.getRect(button).right;
      expect(tester.getSize(find.byType(EffectsBar)).height, 72 + 8);
      effects().setAmount(SoundEffect.delay, 30);
      await settle(tester);
      expect(tester.getRect(button).right, end);
      final onOff = find.descendant(
        of: find.byType(EffectsBar),
        matching: find.byType(GlassSwitch),
      );
      expect(tester.getRect(button).left - tester.getRect(onOff).right, 8);
      expect(tester.getSize(find.byType(EffectsBar)).height, 72 + 8);
      await finish(tester);
    });
  });

  group('the chips', () {
    testWidgets('a changed sound keeps its chip marked until another is picked', (tester) async {
      await open(tester);
      final semantics = tester.ensureSemantics();
      await tap(tester, ownChip('Gym'));
      expect(tester.getSemantics(ownChip('Gym')), isSemantics(label: 'Gym', isSelected: true));
      effects().setAmount(SoundEffect.delay, 30);
      await settle(tester);
      expect(
        tester.getSemantics(ownChip('Gym')),
        isSemantics(label: 'Gym, changed', isSelected: false),
      );
      expect(inBar('Gym, changed'), findsOneWidget);
      await tap(tester, readyMade('Nightcore'));
      effects().setAmount(SoundEffect.delay, 30);
      await settle(tester);
      expect(tester.getSemantics(ownChip('Gym')), isSemantics(label: 'Gym'));
      expect(tester.getSemantics(readyMade('Nightcore')), isSemantics(label: 'Nightcore, changed'));
      semantics.dispose();
      await finish(tester);
    });

    testWidgets('no chip moves while the sheet is open; the last used is first the next time', (
      tester,
    ) async {
      await open(tester);
      double x(String name) => tester.getTopLeft(ownChip(name)).dx;
      expect(x('Gym'), lessThan(x('Late drive')));
      await tap(tester, ownChip('Late drive'));
      expect(names(), ['Late drive', 'Gym']);
      expect(x('Gym'), lessThan(x('Late drive')));
      await closeSheet(tester);
      await tap(tester, find.text('open'));
      expect(x('Late drive'), lessThan(x('Gym')));
      await finish(tester);
    });

    testWidgets('a pick over unsaved changes says so, and Undo works after the sheet closed', (
      tester,
    ) async {
      await open(tester);
      await tap(tester, ownChip('Gym'));
      effects()
        ..setAmount(SoundEffect.delay, 30)
        ..setSoundSpeed(0.7);
      await settle(tester);
      final before = (state(), effects().content);
      await tap(tester, readyMade('Nightcore'));
      expect(find.text('Changes to “Gym” cleared'), findsOneWidget);
      expect(state().pickedId, 'nightcore');
      await closeSheet(tester);
      await tap(tester, find.text('Undo'));
      expect((state(), effects().content), before);
      await finish(tester);
    });

    testWidgets('the chip of the changed sound goes back to the saved one, with the same message', (
      tester,
    ) async {
      await open(tester);
      await tap(tester, ownChip('Gym'));
      effects().setAmount(SoundEffect.delay, 30);
      await settle(tester);
      await tap(tester, ownChip('Gym'));
      expect(find.text('Changes to “Gym” cleared'), findsOneWidget);
      expect((state().pickedId, state().effects.delay), (named('Gym').id, 0));
      await finish(tester);
    });

    testWidgets('effects set by hand have their own message; a saved sound has none', (
      tester,
    ) async {
      await open(tester);
      effects().setAmount(SoundEffect.delay, 30);
      await settle(tester);
      await tap(tester, ownChip('Gym'));
      expect(find.text('Your effects cleared'), findsOneWidget);
      await tap(tester, find.text('Undo'));
      expect((state().effects.delay, state().sourceId), (30, null));
      effects().clear();
      await settle(tester);
      await tap(tester, ownChip('Gym'));
      await tap(tester, ownChip('Late drive'));
      expect(find.text('Undo'), findsNothing);
      await finish(tester);
    });
  });

  group('the save step', () {
    testWidgets('a copy: its words, its first name, and Undo takes it away again', (tester) async {
      await open(tester, hasSounds: false);
      expect(find.text('Your sounds'), findsNothing);
      await tap(tester, readyMade('Slowed + reverb'));
      await tap(tester, inBar('Copy'));
      expect(inStep('Copy “Slowed + reverb”'), findsOneWidget);
      expect(
        inStep('“Slowed + reverb” stays as it is. The copy is yours to change, rename or delete.'),
        findsOneWidget,
      );
      expect(typed(tester), 'My Slowed + reverb');
      final controller = tester.widget<TextField>(field).controller!;
      expect(controller.selection.textInside(controller.text), 'My Slowed + reverb');
      expect(tester.widget<TextField>(field).focusNode!.hasFocus, isTrue);
      expect(inStep('Speed 0.85× · Pitch follows speed'), findsOneWidget);
      expect(inStep('Reverb 40% · Hall · Decay 3\u00a0s, High cut 3\u00a0kHz'), findsOneWidget);
      await tap(tester, inStep('Save copy'));
      expect(find.byType(SaveStep), findsNothing);
      expect(find.text('Saved “My Slowed + reverb”'), findsOneWidget);
      expect(ownChip('My Slowed + reverb'), findsOneWidget);
      expect(state().pickedId, named('My Slowed + reverb').id);
      await closeSheet(tester);
      await tap(tester, find.text('Undo'));
      expect((names().length, state().pickedId), (0, 'slowed'));
      await finish(tester);
    });

    testWidgets('changes to an own sound go into it, and Undo brings back both', (tester) async {
      await open(tester);
      final old = named('Gym');
      await tap(tester, ownChip('Gym'));
      effects().setAmount(SoundEffect.delay, 30);
      await settle(tester);
      await tap(tester, inBar('Save'));
      expect(inStep('Save your changes'), findsOneWidget);
      expect(inStep('Replaces what “Gym” had.'), findsOneWidget);
      expect(field, findsNothing);
      expect(inStep('Compressor 60% · Ratio 8:1'), findsOneWidget);
      await tap(tester, inStep('Save'));
      expect(find.text('Saved your changes to “Gym”'), findsOneWidget);
      expect(named('Gym').content.effects.delay, 30);
      expect(state().pickedId, old.id);
      await closeSheet(tester);
      await tap(tester, find.text('Undo'));
      expect(named('Gym'), old);
      expect((state().startedFromId, state().effects.delay), (old.id, 30));
      await finish(tester);
    });

    testWidgets('or they become a new sound, the first of the row', (tester) async {
      await open(tester);
      final old = named('Gym');
      await tap(tester, ownChip('Gym'));
      effects().setAmount(SoundEffect.delay, 30);
      await settle(tester);
      await tap(tester, inBar('Save'));
      await tap(tester, inStep('Save as a new sound'));
      expect(typed(tester), 'Gym 2');
      expect(tester.widget<TextField>(field).focusNode!.hasFocus, isTrue);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await settle(tester);
      expect(names(), ['Gym 2', 'Gym', 'Late drive']);
      expect(named('Gym'), old);
      expect(
        tester.getTopLeft(ownChip('Gym 2')).dx,
        lessThan(tester.getTopLeft(ownChip('Gym')).dx),
      );
      await finish(tester);
    });

    testWidgets('a change of a ready-made sound and effects set by hand', (tester) async {
      await open(tester);
      await tap(tester, readyMade('Nightcore'));
      effects().setAmount(SoundEffect.delay, 30);
      await settle(tester);
      await tap(tester, inBar('Save'));
      expect(
        inStep('“Nightcore” stays as it is. Your changes become a new sound.'),
        findsOneWidget,
      );
      expect(typed(tester), 'My Nightcore');
      await tap(tester, inStep('Cancel'));
      effects()
        ..clear()
        ..setAmount(SoundEffect.delay, 30);
      await settle(tester);
      await tap(tester, inBar('Save'));
      expect(inStep('Save as your own sound'), findsOneWidget);
      expect(typed(tester), 'My sound');
      await finish(tester);
    });

    testWidgets('the name rules, as the user types', (tester) async {
      await open(tester);
      effects().setAmount(SoundEffect.delay, 30);
      await settle(tester);
      await tap(tester, inBar('Save'));
      Future<void> type(String name) async {
        await tester.enterText(field, name);
        await settle(tester);
      }

      Color? colorOf(String text) => tester.widget<Text>(inStep(text)).style!.color;
      final colors = Theme.of(tester.element(field)).colorScheme;

      await type(' gym ');
      expect(colorOf('You already have a sound called “Gym”.'), colors.error);
      await tap(tester, inStep('Save'));
      expect(find.byType(SaveStep), findsOneWidget, reason: 'refused');
      await type('NIGHTCORE');
      expect(inStep('“Nightcore” is a ready-made sound. Pick another name.'), findsOneWidget);
      await type('');
      expect(inStep('Type a name first.'), findsNothing);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await settle(tester);
      expect(inStep('Type a name first.'), findsOneWidget);
      expect(tester.widget<TextField>(field).focusNode!.hasFocus, isTrue);
      await type('夜' * 19);
      expect(find.textContaining(' / 30'), findsNothing);
      await type('비' * 20);
      expect(inStep('20 / 30'), findsOneWidget);
      // Each is one letter to the user and several code units.
      await type('👨‍👩‍👧' * 31);
      expect(typed(tester), '👨‍👩‍👧' * 30);
      expect(inStep('30 / 30'), findsOneWidget);
      expect(colorOf('Names can be up to 30 characters.'), isNot(colors.error));
      await type('  Gym   at home ');
      await tap(tester, inStep('Save'));
      expect(names().first, 'Gym at home');
      await finish(tester);
    });

    testWidgets('it follows a change below, keeps a typed name, and closes with nothing to save', (
      tester,
    ) async {
      await open(tester);
      await tap(tester, readyMade('Nightcore'));
      await tap(tester, inBar('Copy'));
      effects().setAmount(SoundEffect.delay, 30);
      await settle(tester);
      expect(inStep('Save as your own sound'), findsOneWidget);
      expect(inStep('Delay 30%'), findsOneWidget);
      effects().pickSound('slowed');
      await settle(tester);
      expect(typed(tester), 'My Slowed + reverb');
      await tester.enterText(field, 'Party');
      await settle(tester);
      effects().pickSound('nightcore');
      await settle(tester);
      expect(inStep('Copy “Nightcore”'), findsOneWidget);
      expect(typed(tester), 'Party');
      // Every effect and slider back off: nothing left to save.
      effects().clear();
      await settle(tester);
      expect(find.byType(SaveStep), findsNothing);
      await finish(tester);
    });

    testWidgets('a typed name outlives scrolling it far away', (tester) async {
      await open(tester, size: const Size(360, 640));
      await tap(tester, readyMade('Nightcore'));
      await tap(tester, inBar('Copy'));
      await tester.enterText(field, 'Party');
      final list = find.byType(CustomScrollView);
      await tester.drag(list, const Offset(0, -2000));
      await settle(tester);
      await tester.drag(list, const Offset(0, 3000));
      await settle(tester);
      expect(typed(tester), 'Party');
      await finish(tester);
    });

    testWidgets('opened from far down, the sheet goes to its top', (tester) async {
      await open(tester);
      await tap(tester, readyMade('Nightcore'));
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -2000));
      await settle(tester);
      await tester.tap(inBar('Copy'));
      await settle(tester);
      expect(inStep('Copy “Nightcore”').hitTestable(), findsOneWidget);
      expect(find.text('Equalizer').hitTestable(), findsOneWidget);
      await finish(tester);
    });

    testWidgets('Escape and Back close the step, not the sheet', (tester) async {
      await open(tester);
      await tap(tester, readyMade('Nightcore'));
      await tap(tester, inBar('Copy'));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(tester);
      final focused = FocusManager.instance.primaryFocus!.context!;
      expect(focused.findAncestorWidgetOfExactType<EffectsBar>(), isNotNull);
      expect(find.byType(SaveStep), findsNothing);
      expect(find.byType(EffectsSheet), findsOneWidget);
      await tap(tester, inBar('Copy'));
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.byType(SaveStep), findsNothing);
      expect(find.byType(EffectsSheet), findsOneWidget);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.byType(EffectsSheet), findsNothing);
      await finish(tester);
    });
  });

  group('Add your own sound', () {
    final addChip = find.byType(AddSoundChip);
    Finder addIn(Type row) => find.descendant(of: find.byType(row), matching: addChip);
    final pitch = find.byType(SpeedPitchSliders);
    Finder effect(SoundEffect effect) =>
        find.byWidgetPredicate((widget) => widget is EffectTile && widget.effect == effect);
    bool hasFocus(WidgetTester tester) => tester.widget<TextField>(field).focusNode!.hasFocus;
    ScrollPosition scrollOf(WidgetTester tester) =>
        tester.widget<CustomScrollView>(find.byType(CustomScrollView)).controller!.position;
    const note = 'Set a speed, a pitch or an effect below. What you set shows here, ready to save.';
    const missing = 'Set a speed, a pitch or an effect first.';

    testWidgets('ends Ready-made until there is a sound, and then Your sounds; never two, and none '
        'while Edit is open', (tester) async {
      await open(tester, hasSounds: false);
      void expectIn(Type row) {
        expect(addChip, findsOneWidget);
        expect(addIn(row), findsOneWidget);
      }

      expect(find.text('Your sounds'), findsNothing);
      expectIn(ReadyMadeChips);
      expect(
        tester.getTopLeft(addChip).dx,
        greaterThan(tester.getTopRight(readyMade('Sing along')).dx),
      );
      await tap(tester, addChip);
      effects().setAmount(SoundEffect.reverb, 30);
      await settle(tester);
      await tap(tester, inStep('Save'));
      expect(find.text('Your sounds'), findsOneWidget);
      expectIn(YourSounds);
      expect(
        tester.getTopLeft(addChip).dx,
        greaterThan(tester.getTopRight(ownChip('My sound')).dx),
      );
      await tap(tester, find.text('Undo'));
      expect(find.text('Your sounds'), findsNothing);
      expectIn(ReadyMadeChips);

      saveSounds();
      await settle(tester);
      await tap(tester, find.text('Edit'));
      expect(addChip, findsNothing);
      await tap(tester, find.text('Done'));
      expectIn(YourSounds);
      final actions = container.read(ownSoundActionsProvider);
      for (final sound in own().all) {
        actions.delete(sound.id);
      }
      await settle(tester);
      expectIn(ReadyMadeChips);
      await finish(tester);
    });

    testWidgets('a restore without own sounds brings it back to Ready-made', (tester) async {
      await open(tester);
      expect(addIn(YourSounds), findsOneWidget);
      await container.read(effectsStoreProvider).save(state(), ownSounds: const OwnSounds());
      await effects().reloadSaved();
      await settle(tester);
      expect(addIn(ReadyMadeChips), findsOneWidget);
      expect(find.text('Your sounds'), findsNothing);
      await finish(tester);
    });

    testWidgets('opens an empty step that fills in, empties again, and stays open', (tester) async {
      await open(tester, hasSounds: false);
      await tap(tester, addChip);
      expect(inStep('Make your own sound'), findsOneWidget);
      expect(inStep(note), findsOneWidget);
      expect(inStep('Nothing yet'), findsOneWidget);
      expect(find.text('Tap a tile to switch it on. Drag it sideways to set how much.'), findsOne);
      expect((typed(tester), hasFocus(tester)), ('My sound', true));

      effects().toggleSpeed();
      await settle(tester);
      expect(inStep('Make your own sound'), findsOneWidget, reason: 'the title stays');
      expect(inStep(note), findsNothing);
      expect(inStep('Nothing yet'), findsNothing);
      expect(inStep('Speed 0.85×'), findsOneWidget);
      effects().toggle(SoundEffect.reverb);
      await settle(tester);
      expect(find.textContaining('Reverb', findRichText: true), findsWidgets);
      await tester.enterText(field, 'Party');

      effects()
        ..toggleSpeed()
        ..toggle(SoundEffect.reverb);
      await settle(tester);
      expect(inStep('Nothing yet'), findsOneWidget);
      expect(inStep(note), findsOneWidget);
      expect(typed(tester), 'Party');

      effects().setAmount(SoundEffect.delay, 30);
      await settle(tester);
      effects().setOn(isOn: false);
      await settle(tester);
      expect(inStep('Delay 30%'), findsOneWidget, reason: 'switched off, it is still set');
      effects().toggle(SoundEffect.delay);
      await settle(tester);
      expect(inStep('Nothing yet'), findsOneWidget);
      effects().setAmount(SoundEffect.delay, 30);
      await settle(tester);
      expect(inStep('Delay 30%'), findsOneWidget);
      expect(inStep('Make your own sound'), findsOneWidget);
      await tap(tester, inStep('Save'));
      expect(names(), ['Party']);
      expect(state().pickedId, named('Party').id);
      await finish(tester);
    });

    testWidgets('Save with nothing set says what is missing until something is set', (
      tester,
    ) async {
      await open(tester, hasSounds: false);
      await tap(tester, addChip);
      await tap(tester, inStep('Save'));
      expect(names(), isEmpty);
      expect(inStep('Nothing yet'), findsNothing);
      final error = Theme.of(tester.element(field)).colorScheme.error;
      expect(tester.widget<Text>(inStep(missing)).style!.color, error);
      effects().setAmount(SoundEffect.delay, 30);
      await settle(tester);
      expect(inStep(missing), findsNothing);
      effects().setAmount(SoundEffect.delay, 0);
      await settle(tester);
      expect(inStep('Nothing yet'), findsOneWidget);
      await finish(tester);
    });

    testWidgets('Cancel, Back, Escape and Edit close it; a keyboard is then on the chip', (
      tester,
    ) async {
      await open(tester);
      void expectClosed() {
        expect(find.byType(SaveStep), findsNothing);
        final focused = FocusManager.instance.primaryFocus!.context!;
        expect(focused.findAncestorWidgetOfExactType<AddSoundChip>(), isNotNull);
      }

      await tap(tester, addChip);
      await tap(tester, inStep('Cancel'));
      expectClosed();
      await tap(tester, addChip);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expectClosed();
      await tap(tester, addChip);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(tester);
      expectClosed();
      await tap(tester, addChip);
      await tap(tester, find.text('Edit'));
      expect(find.byType(SaveStep), findsNothing);
      expect(find.byType(EffectsSheet), findsOneWidget);
      await finish(tester);
    });

    testWidgets('always makes a new sound of what is set', (tester) async {
      await open(tester);
      Future<void> expectStep(String title, String? note, String name, {String? button}) async {
        await settle(tester);
        await tap(tester, addChip);
        expect(inStep(title), findsOneWidget);
        if (note != null) expect(inStep(note), findsOneWidget);
        expect(typed(tester), name);
        expect(inStep('Save into “Gym”'), findsNothing);
        expect(inStep(button ?? 'Save'), findsOneWidget);
        await tap(tester, inStep('Cancel'));
      }

      effects().setAmount(SoundEffect.delay, 30);
      await expectStep('Save as your own sound', null, 'My sound');
      effects().pickSound('nightcore');
      await expectStep(
        'Copy “Nightcore”',
        '“Nightcore” stays as it is. The copy is yours to change, rename or delete.',
        'My Nightcore',
        button: 'Save copy',
      );
      effects().setAmount(SoundEffect.delay, 30);
      await expectStep(
        'Save as your own sound',
        '“Nightcore” stays as it is. Your changes become a new sound.',
        'My Nightcore',
      );
      final gym = named('Gym');
      effects().pickSound(gym.id);
      await expectStep(
        'Copy “Gym”',
        '“Gym” stays as it is. The copy is yours to change, rename or delete.',
        'Gym 2',
        button: 'Save copy',
      );
      effects().setAmount(SoundEffect.delay, 30);
      await expectStep(
        'Save as a new sound',
        '“Gym” stays as it is. Your changes become a new sound.',
        'Gym 2',
      );
      await tap(tester, addChip);
      await tap(tester, inStep('Save'));
      expect((names().first, named('Gym')), ('Gym 2', gym));
      await finish(tester);
    });

    testWidgets('a copy of an own sound is saved while Save in the bar is greyed', (tester) async {
      await open(tester);
      await tap(tester, ownChip('Gym'));
      await tap(tester, addChip);
      await tap(tester, inStep('Save copy'));
      expect(names(), ['Gym 2', 'Gym', 'Late drive']);
      expect(named('Gym 2').content, named('Gym').content);
      await finish(tester);
    });

    testWidgets(
      'while the step of Save is open, it becomes the one for a new sound, with the typed '
      'name',
      (tester) async {
        await open(tester);
        await tap(tester, ownChip('Gym'));
        effects().setAmount(SoundEffect.delay, 30);
        await settle(tester);
        await tap(tester, inBar('Save'));
        await tap(tester, inStep('Save as a new sound'));
        await tester.enterText(field, 'Party');
        await settle(tester);
        await tap(tester, addChip);
        expect(inStep('Save into “Gym”'), findsNothing);
        expect((typed(tester), hasFocus(tester)), ('Party', true));
        await finish(tester);
      },
    );

    testWidgets(
      'from far down, Save and the chip go back to the step with the name; in sight, Save '
      'closes it',
      (tester) async {
        await open(tester, hasSounds: false);
        await tap(tester, addChip);
        effects().setAmount(SoundEffect.delay, 30);
        await settle(tester);
        Future<void> scrollDown() async {
          FocusManager.instance.primaryFocus!.unfocus();
          scrollOf(tester).jumpTo(scrollOf(tester).maxScrollExtent);
          await settle(tester);
          expect(inStep('Make your own sound').hitTestable(), findsNothing);
        }

        await scrollDown();
        await tap(tester, inBar('Save'));
        expect(inStep('Make your own sound').hitTestable(), findsOneWidget);
        expect(hasFocus(tester), isTrue);
        final controller = tester.widget<TextField>(field).controller!;
        expect(controller.selection.textInside(controller.text), 'My sound');

        await tester.enterText(field, 'Party');
        await scrollDown();
        tester.widget<AddSoundChip>(addChip).onTap();
        await settle(tester);
        expect(inStep('Make your own sound').hitTestable(), findsOneWidget);
        expect((typed(tester), hasFocus(tester)), ('Party', true));
        await tap(tester, inBar('Save'));
        expect(find.byType(SaveStep), findsNothing);
        await finish(tester);
      },
    );

    testWidgets('no tile moves while the step fills in and empties out of sight', (tester) async {
      await open(tester, hasSounds: false);
      await tap(tester, addChip);
      FocusManager.instance.primaryFocus!.unfocus();
      scrollOf(tester).jumpTo(scrollOf(tester).maxScrollExtent - 40);
      await settle(tester);
      expect(inStep('Nothing yet').hitTestable(), findsNothing);
      final tile = effect(SoundEffect.phaser);
      final place = tester.getRect(tile);
      for (final amount in [30, 0]) {
        effects().setAmount(SoundEffect.phaser, amount);
        await tester.pump();
        expect(tester.getRect(tile), place);
        effects().setAmount(SoundEffect.delay, amount);
        await settle(tester);
        expect(tester.getRect(tile), place);
      }
      await finish(tester);
    });

    testWidgets('a tap on a tile keeps the step where it is', (tester) async {
      await open(tester, hasSounds: false);
      await tap(tester, addChip);
      final before = scrollOf(tester).pixels;
      effects().togglePitch();
      await settle(tester);
      expect(scrollOf(tester).pixels, before);
      expect(pitch, findsOneWidget);
      await finish(tester);
    });

    testWidgets('says whether its step is open, and a press shows no highlight', (tester) async {
      await open(tester, hasSounds: false);
      final semantics = tester.ensureSemantics();
      Matcher chip({required bool isOpen}) => isSemantics(
        isButton: true,
        label: 'Add your own sound',
        hasExpandedState: true,
        isExpanded: isOpen,
        hasSelectedState: false,
      );
      expect(tester.getSemantics(addChip), chip(isOpen: false));
      final well = tester.widget<InkWell>(
        find.descendant(of: addChip, matching: find.byType(InkWell)),
      );
      expect(well.overlayColor!.resolve({WidgetState.pressed}), Colors.transparent);
      await tap(tester, addChip);
      expect(tester.getSemantics(addChip), chip(isOpen: true));
      await expectAccessibleTapTargets(tester);
      semantics.dispose();
      await finish(tester);
    });

    const keyboards = [
      (name: '360 × 640', size: Size(360, 640), keyboard: 290.0),
      (name: 'landscape', size: Size(640, 360), keyboard: 190.0),
    ];
    for (final (:name, :size, :keyboard) in keyboards) {
      testWidgets('$name with the keyboard: the name, and Enter with nothing set', (tester) async {
        await open(tester, size: size, hasSounds: false);
        await tap(tester, addChip);
        tester.view.viewInsets = FakeViewPadding(bottom: keyboard * tester.view.devicePixelRatio);
        await settle(tester);
        expect(field.hitTestable(), findsOneWidget);
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await settle(tester);
        expect(inStep(missing).hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
        await finish(tester);
      });
    }

    for (final variant in themeVariants) {
      for (final size in const [Size(360, 800), Size(915, 412)]) {
        testWidgets('${variant.name}, ${size.width.round()} wide: the empty step fits', (
          tester,
        ) async {
          await open(
            tester,
            size: size,
            brightness: variant.brightness,
            textScale: variant.textScale,
            hasSounds: false,
          );
          await tap(tester, addChip);
          expect(inStep('Make your own sound').hitTestable(), findsOneWidget);
          await tap(tester, inStep('Save'));
          expect(inStep(missing), findsOneWidget);
          effects().toggle(SoundEffect.reverb);
          await settle(tester);
          await tap(tester, inStep('Save'));
          expect(addIn(YourSounds), findsOneWidget);
          expect(tester.takeException(), isNull);
          await finish(tester);
        });
      }
    }
  });

  group('Edit', () {
    Finder action(String label) => find.bySemanticsLabel(label);

    testWidgets('lists every sound with what it sets, and Done brings the chips back', (
      tester,
    ) async {
      await open(tester);
      await tap(tester, find.text('Edit'));
      expect(find.text('Speed 1.1×, Compressor, Stereo width'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Gym')).dy,
        lessThan(tester.getTopLeft(find.text('Late drive')).dy),
      );
      await tap(tester, find.text('Done'));
      expect(find.text('Speed 1.1×, Compressor, Stereo width'), findsNothing);
      expect(ownChip('Gym'), findsOneWidget);
      await finish(tester);
    });

    testWidgets('Rename, with the same rules, and Undo after the sheet closed', (tester) async {
      await open(tester);
      final semantics = tester.ensureSemantics();
      await tap(tester, find.text('Edit'));
      await tap(tester, action('Rename “Gym”'));
      expect(typed(tester), 'Gym');
      await tester.enterText(field, 'late DRIVE');
      await settle(tester);
      await tap(tester, find.text('Rename'));
      expect(find.text('You already have a sound called “Late drive”.'), findsOneWidget);
      await tester.enterText(field, 'GYM');
      await settle(tester);
      expect(find.textContaining('You already'), findsNothing, reason: 'its own name');
      await tester.enterText(field, 'Gym at home');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await settle(tester);
      expect(find.text('Renamed to “Gym at home”'), findsOneWidget);
      expect(names(), ['Gym at home', 'Late drive']);
      await closeSheet(tester);
      await tap(tester, find.text('Undo'));
      expect(names(), ['Gym', 'Late drive']);
      semantics.dispose();
      await finish(tester);
    });

    testWidgets('on a full phone Rename and Delete say so, and nothing changed', (tester) async {
      await open(tester);
      final semantics = tester.ensureSemantics();
      await tap(tester, find.text('Edit'));
      settings.isFull = true;
      await tap(tester, action('Rename “Gym”'));
      await tester.enterText(field, 'Gym at home');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await settle(tester);
      expect(find.text('Couldn’t save. Nothing was changed.'), findsOneWidget);
      expect(find.textContaining('Renamed to'), findsNothing);
      expect(names(), ['Gym', 'Late drive']);
      await tap(tester, action('Delete “Gym”'));
      expect(find.text('Couldn’t save. Nothing was changed.'), findsOneWidget);
      expect(names(), ['Gym', 'Late drive']);
      semantics.dispose();
      await finish(tester);
    });

    testWidgets('Cancel, Back and the same name change nothing and say nothing', (tester) async {
      await open(tester);
      final semantics = tester.ensureSemantics();
      await tap(tester, find.text('Edit'));
      await tap(tester, action('Rename “Gym”'));
      await tester.enterText(field, 'Other');
      await tap(tester, find.text('Cancel'));
      expect(field, findsNothing);
      await tap(tester, action('Rename “Gym”'));
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(field, findsNothing);
      expect(find.text('Done'), findsOneWidget);
      await tap(tester, action('Rename “Gym”'));
      await tap(tester, find.text('Rename'));
      expect(field, findsNothing);
      expect(find.text('Undo'), findsNothing);
      expect(names(), ['Gym', 'Late drive']);
      semantics.dispose();
      await finish(tester);
    });

    testWidgets('Delete at once; what plays stays, and Undo puts the sound back in its place', (
      tester,
    ) async {
      await open(tester);
      final semantics = tester.ensureSemantics();
      await tap(tester, ownChip('Gym'));
      final old = named('Gym');
      await tap(tester, find.text('Edit'));
      await tap(tester, action('Delete “Gym”'));
      expect(find.text('Deleted “Gym”'), findsOneWidget);
      expect(names(), ['Late drive']);
      expect(state().effects.compressor, 60);
      expect(inBar('3 effects on'), findsOneWidget);
      await tap(tester, find.text('Undo'));
      expect(own().all.first, old);
      expect(state().pickedId, old.id);
      expect(
        tester.getTopLeft(find.text('Late drive')).dy,
        greaterThan(tester.getTopLeft(action('Delete “Gym”')).dy),
      );
      await tap(tester, action('Delete “Late drive”'));
      await closeSheet(tester);
      await tap(tester, find.text('Undo'));
      expect(names(), ['Gym', 'Late drive']);
      semantics.dispose();
      await finish(tester);
    });

    testWidgets('the last one takes the row with it; Undo brings the chips', (tester) async {
      await open(tester);
      final semantics = tester.ensureSemantics();
      await tap(tester, find.text('Edit'));
      await tap(tester, action('Delete “Gym”'));
      await tap(tester, action('Delete “Late drive”'));
      expect(find.text('Your sounds'), findsNothing);
      await tap(tester, find.text('Undo'));
      expect(find.text('Edit'), findsOneWidget);
      expect(ownChip('Late drive'), findsOneWidget);
      semantics.dispose();
      await finish(tester);
    });

    testWidgets('Save closes the list, and Edit closes the save step', (tester) async {
      await open(tester);
      await tap(tester, readyMade('Nightcore'));
      await tap(tester, find.text('Edit'));
      await tap(tester, inBar('Copy'));
      expect(find.text('Done'), findsNothing);
      expect(find.byType(SaveStep), findsOneWidget);
      await tap(tester, find.text('Edit'));
      expect(find.byType(SaveStep), findsNothing);
      expect(find.text('Done'), findsOneWidget);
      await finish(tester);
    });
  });

  group('the keyboard', () {
    Future<void> showKeyboard(WidgetTester tester, double height) async {
      tester.view.viewInsets = FakeViewPadding(bottom: height * tester.view.devicePixelRatio);
      await settle(tester);
    }

    const phones = [
      (name: '360 × 640', size: Size(360, 640), keyboard: 290.0),
      (name: 'landscape', size: Size(640, 360), keyboard: 190.0),
    ];
    for (final (:name, :size, :keyboard) in phones) {
      testWidgets('$name: the name field is in sight above it, and the buttons can be reached', (
        tester,
      ) async {
        await open(tester, size: size);
        await tap(tester, readyMade('Slowed + reverb'));
        await tap(tester, inBar('Copy'));
        await showKeyboard(tester, keyboard);
        final sheet = tester.getRect(find.byType(EffectsSheet));
        expect(sheet.bottom, lessThanOrEqualTo(size.height - keyboard));
        final box = tester.getRect(field);
        expect(box.top, greaterThanOrEqualTo(sheet.top));
        expect(box.bottom, lessThanOrEqualTo(sheet.bottom));
        expect(field.hitTestable(), findsOneWidget);
        expect(box.height, 56);
        await tester.enterText(field, 'Party');
        await settle(tester);
        await tap(tester, inStep('Save copy'));
        expect(names().first, 'Party');
        await finish(tester);
      });
    }

    testWidgets('a name field that opens half under the bar comes into sight', (tester) async {
      await open(tester, more: 22);
      final semantics = tester.ensureSemantics();
      await tap(tester, readyMade('Nightcore'));
      await tap(tester, find.text('Edit'));
      const label = 'Rename “A name of thirty characters 12”';
      final button = find.bySemanticsLabel(label);
      await tester.ensureVisible(button);
      await settle(tester);
      final bar = tester.getRect(find.byType(EffectsBar));
      final position = tester
          .state<ScrollableState>(
            find
                .descendant(
                  of: find.byType(CustomScrollView),
                  matching: find.byWidgetPredicate(
                    (widget) => widget is Scrollable && widget.axisDirection == AxisDirection.down,
                  ),
                )
                .first,
          )
          .position;
      position.jumpTo(position.pixels + tester.getRect(button).bottom - bar.bottom - 10);
      await tester.pump();
      await tester.tapAt(Offset(tester.getCenter(button).dx, bar.bottom + 4));
      await settle(tester);
      await settle(tester); // The field gets the focus, and then the sheet scrolls.
      expect(tester.getRect(field).top, greaterThanOrEqualTo(bar.bottom));
      semantics.dispose();
      await finish(tester);
    });
  });

  group('layouts', () {
    const sizes = [Size(360, 800), Size(915, 412)];
    for (final variant in themeVariants) {
      for (final size in sizes) {
        testWidgets('${variant.name}, ${size.width.round()} wide: 24 sounds with long names, the '
            'save step and the list fit', (tester) async {
          await open(
            tester,
            size: size,
            brightness: variant.brightness,
            textScale: variant.textScale,
            more: 22,
          );
          final semantics = tester.ensureSemantics();
          expect(own().all, hasLength(24));
          expect(tester.takeException(), isNull);
          effects()
            ..pickSound(named('A name of thirty characters 20').id)
            ..setAmount(SoundEffect.reverb, 40);
          await settle(tester);
          await tap(tester, inBar('Save'));
          expect(inStep('Save your changes').hitTestable(), findsOneWidget);
          await tap(tester, inStep('Save as a new sound'));
          expect(typed(tester), 'A name of thirty characters 2');
          await tap(tester, inStep('Save'));
          expect(names(), hasLength(25));
          await tap(tester, find.text('Edit'));
          await tap(tester, find.bySemanticsLabel('Rename “Gym”'));
          expect(tester.takeException(), isNull);
          semantics.dispose();
          await finish(tester);
        });
      }
    }

    testWidgets('the picked one of 24 is in sight when the sheet opens', (tester) async {
      await open(tester, more: 22);
      await closeSheet(tester);
      final id = own().all.last.id;
      effects().pickSound(id);
      // Last again, as if the others were used since.
      for (final sound in own().all.reversed.toList()) {
        if (sound.id != id) effects().pickSound(sound.id);
      }
      effects().pickSound(id);
      await settle(tester);
      await tap(tester, find.text('open'));
      expect(ownChip(named(own().byId(id)!.name).name).hitTestable(), findsOneWidget);
      await finish(tester);
    });

    testWidgets('targets are at least 48 and have names', (tester) async {
      await open(tester);
      await tap(tester, ownChip('Gym'));
      effects().setAmount(SoundEffect.delay, 30);
      await settle(tester);
      await tap(tester, find.text('Edit'));
      await expectAccessibleTapTargets(tester);
      await tap(tester, inBar('Save'));
      await expectAccessibleTapTargets(tester);
      await finish(tester);
    });

    testWidgets('a press on the new buttons shows no highlight', (tester) async {
      await open(tester);
      await tap(tester, readyMade('Nightcore'));
      for (final target in [inBar('Copy'), find.text('Edit'), ownChip('Gym')]) {
        final well = tester.widget<InkWell>(
          find.ancestor(of: target, matching: find.byType(InkWell)).first,
        );
        expect(well.overlayColor!.resolve({WidgetState.pressed}), Colors.transparent);
      }
      await finish(tester);
    });
  });

  testWidgets('"Set by Gym." in the settings of an effect that Gym switches on', (tester) async {
    await open(tester);
    final semantics = tester.ensureSemantics();
    await tap(tester, ownChip('Gym'));
    await tap(tester, find.bySemanticsLabel(RegExp('^Compressor settings')));
    expect(find.text('Set by Gym.'), findsOneWidget);
    effects().setSetting(EffectSetting.compressorRatio, 4);
    await settle(tester);
    expect(find.text('Set by Gym.'), findsNothing);
    semantics.dispose();
    await finish(tester);
  });

  testWidgets('"Pitch follows speed" is as high with either line under it', (tester) async {
    await open(tester, hasSounds: false);
    double height() => tester.getSize(find.byType(SpeedPitchSliders)).height;
    final before = height();
    effects().setSoundSpeed(0.85);
    await settle(tester);
    expect(state().effects.isOn, isTrue);
    expect(height(), before);
    await finish(tester);
  });

  group('a double tap', () {
    Map<SoundEffect, int> amounts() => {
      for (final effect in SoundEffect.values) effect: state().amountOf(effect),
    };

    testWidgets('on the bin deletes one sound, and Undo brings it back', (tester) async {
      await open(tester);
      await tap(tester, find.text('Edit'));
      await doubleTap(tester, find.bySemanticsLabel('Delete “Gym”'));
      await settle(tester);
      expect(names(), ['Late drive']);
      await tap(tester, find.text('Undo'));
      expect(names(), unorderedEquals(['Gym', 'Late drive']));
      await finish(tester);
    });

    testWidgets('on Rename of a sound deletes no sound', (tester) async {
      await open(tester, more: 6);
      final count = names().length;
      await tap(tester, find.text('Edit'));
      await tap(tester, find.bySemanticsLabel('Rename “Gym”'));
      // The end of the button, where the bin of a row comes.
      final place = tester.getRect(
        find.ancestor(of: find.text('Rename'), matching: find.byType(QuietButton)),
      );
      await doubleTapAt(tester, place.centerRight - const Offset(4, 12));
      await settle(tester);
      expect(names(), hasLength(count));
      expect(find.byType(TextField), findsNothing);
      await finish(tester);
    });

    for (final button in ['Save copy', 'Cancel']) {
      testWidgets('on "$button" of the save step changes no effect', (tester) async {
        await open(tester);
        await tap(tester, readyMade('Nightcore'));
        await tap(tester, inBar('Copy'));
        await tester.ensureVisible(inStep(button));
        await tester.pump();
        final before = (amounts(), state().pickedId);
        // At its left end, where a tile comes, not that tile's settings button.
        final place = tester.getRect(
          find.ancestor(of: inStep(button), matching: find.byType(QuietButton)),
        );
        await doubleTapAt(tester, place.centerLeft + const Offset(8, 0));
        await settle(tester);
        expect(find.byType(SaveStep), findsNothing);
        expect(amounts(), before.$1);
        if (button == 'Cancel') expect(state().pickedId, before.$2);
        await finish(tester);
      });
    }

    testWidgets('on "Copy" in the bar leaves the save step open', (tester) async {
      await open(tester);
      await tap(tester, readyMade('Nightcore'));
      await doubleTap(tester, inBar('Copy'));
      await settle(tester);
      expect(find.byType(SaveStep), findsOneWidget);
      await tap(tester, inBar('Copy'));
      expect(find.byType(SaveStep), findsNothing);
      await finish(tester);
    });

    testWidgets('on "Add your own sound" changes nothing at the top of the sheet', (tester) async {
      await open(tester, size: const Size(360, 640), more: 6);
      final before = amounts();
      final add = find.byType(AddSoundChip).last;
      await tester.ensureVisible(add);
      await tester.pump();
      await doubleTap(tester, add);
      await settle(tester);
      expect(find.byType(SaveStep), findsOneWidget);
      expect(amounts(), before);
      await finish(tester);
    });
  });
}
