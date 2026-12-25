import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/playback/speed_pitch_controller.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/data/sound/effects_controller.dart';
import 'package:music_player/data/sound/own_sounds.dart';
import 'package:music_player/features/sound/effects/effects_sheet.dart';
import 'package:music_player/platform/fake_effects_service.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';

/// Each write waits for [gate] while it is set, then fails when [isFull].
class _SlowStore extends InMemorySettingsStore {
  Completer<void>? gate;
  bool isFull = false;

  @override
  Future<void> write(Map<String, Object?> settings) async {
    await gate?.future;
    if (isFull) throw const FileSystemException('full', 'settings.json');
    await super.write(settings);
  }
}

/// "Your sounds" while a write takes long or fails: what the app says is what is on the disk.
void main() {
  late FakeEffectsService service;
  late FakeSoundService sound;
  late ProviderContainer container;
  late _SlowStore settings;

  setUpAll(loadAppFonts);
  setUp(() {
    settings = _SlowStore();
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
  List<String> names() => [for (final s in container.read(ownSoundsProvider).all) s.name];

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  Future<void> open(WidgetTester tester) async {
    usePhoneWindow(tester, size: const Size(360, 800));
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
          disableAnimations: true,
        ),
      ),
    );
    await settle(tester);
    final actions = container.read(ownSoundActionsProvider);
    for (final name in ['Late drive', 'Gym']) {
      effects()
        ..clear()
        ..setAmount(SoundEffect.reverb, name == 'Gym' ? 60 : 30);
      actions.saveNew(name);
    }
    effects().clear();
    await settle(tester);
    await tester.tap(find.text('open'));
    await settle(tester);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await settle(tester);
  }

  Finder action(String label) => find.bySemanticsLabel(label);
  const failed = 'Couldn’t save. Nothing was changed.';

  Future<void> closeSheet(WidgetTester tester) async {
    Navigator.of(tester.element(find.byType(EffectsSheet))).pop();
    await settle(tester);
    expect(find.byType(EffectsSheet), findsNothing);
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
  }

  testWidgets('Delete, sheet closed, then the write fails: told', (tester) async {
    await open(tester);
    final semantics = tester.ensureSemantics();
    await tap(tester, find.text('Edit'));
    settings
      ..gate = Completer()
      ..isFull = true;
    await tap(tester, action('Delete “Gym”'));
    expect(names(), ['Late drive']);
    await closeSheet(tester);
    settings.gate!.complete();
    await settle(tester);
    expect(names(), ['Gym', 'Late drive'], reason: 'taken back');
    semantics.dispose();
    expect(find.text(failed), findsOneWidget);
    await finish(tester);
  });

  testWidgets('Delete, sheet closed, then the write is done: Undo is offered', (tester) async {
    await open(tester);
    final semantics = tester.ensureSemantics();
    await tap(tester, find.text('Edit'));
    settings.gate = Completer();
    await tap(tester, action('Delete “Gym”'));
    await closeSheet(tester);
    settings.gate!.complete();
    await settle(tester);
    semantics.dispose();
    expect(find.text('Undo'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('a new sound that fails while the user goes on changing', (tester) async {
    await open(tester);
    effects().setAmount(SoundEffect.delay, 40);
    await settle(tester);
    settings
      ..gate = Completer()
      ..isFull = true;
    final undo = container.read(ownSoundActionsProvider).saveNew('Hall');
    final stored = effects().stored;
    effects().setAmount(SoundEffect.delay, 70);
    settings.gate!.complete();
    await tester.runAsync(() => stored.then((_) {}, onError: (_) {}));
    undo().ignore();
    await settle(tester);
    expect(names(), ['Gym', 'Late drive']);
    final state = container.read(effectsProvider);
    expect(state.sourceId, isNull);
    expect(state.amountOf(SoundEffect.delay), 70);
    await finish(tester);
  });

  testWidgets('Rename fails, then a later write works: file and app agree', (tester) async {
    await open(tester);
    final actions = container.read(ownSoundActionsProvider);
    final gym = container.read(ownSoundsProvider).all.first;
    settings.isFull = true;
    final undo = actions.rename(gym.id, 'Gym 2');
    await tester.runAsync(() => effects().stored.then((_) {}, onError: (_) {}));
    settings.isFull = false; // Space again before the change is taken back.
    await undo();
    await settle(tester);
    expect(names(), ['Gym', 'Late drive']);
    expect('${settings.saved}', contains('Gym'));
    expect('${settings.saved}', isNot(contains('Gym 2')));
    await finish(tester);
  });

  testWidgets('Undo of a delete that can not be written: told', (tester) async {
    await open(tester);
    final semantics = tester.ensureSemantics();
    await tap(tester, find.text('Edit'));
    await tap(tester, action('Delete “Gym”'));
    expect('${settings.saved}', isNot(contains('Gym')));
    settings.isFull = true;
    await tap(tester, find.text('Undo'));
    semantics.dispose();
    expect(names(), ['Gym', 'Late drive'], reason: 'the app shows it again');
    expect('${settings.saved}', isNot(contains('Gym')), reason: 'but it is not on the disk');
    expect(find.text('Couldn’t undo.'), findsOneWidget);

    settings.isFull = false;
    await tap(tester, find.text('Try again'));
    expect(names(), ['Gym', 'Late drive']);
    expect('${settings.saved}', contains('Gym'));
    await finish(tester);
  });
}
