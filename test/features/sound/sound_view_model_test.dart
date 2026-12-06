import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/data/sound/eq_math.dart';
import 'package:music_player/features/sound/sound_view_model.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';

void main() {
  late FakeSoundService engine;
  late ProviderContainer container;

  setUp(() async {
    engine = FakeSoundService();
    container = ProviderContainer(overrides: [soundServiceProvider.overrideWithValue(engine)]);
    container.listen(soundViewModelProvider, (_, _) {});
    await pumpEventQueue();
  });
  tearDown(() {
    container.dispose();
    engine.dispose();
  });

  SoundPageState page() => container.read(soundViewModelProvider);
  SoundViewModel viewModel() => container.read(soundViewModelProvider.notifier);

  test('opens on the output that plays now, with that output\'s settings', () {
    expect(page().selectedOutputId, SoundOutput.phoneId);
    expect(page().selectedOutput!.sound, FakeSoundService.phoneDefault);
    expect(page().newDeviceNoticeId, isNull);
  });

  test('switching chips shows and edits that output\'s settings', () async {
    viewModel().selectOutput(SoundOutput.usbId);
    expect(page().selectedOutput!.sound.isEqOn, isFalse);
    viewModel().setEqOn(true);
    await pumpEventQueue();
    expect(engine.saved.single.id, SoundOutput.usbId);
    expect(engine.saved.single.sound.isEqOn, isTrue);
    expect(engine.state.outputById(SoundOutput.phoneId)!.sound, FakeSoundService.phoneDefault);
  });

  test(
    'each change is one save; a burst while a save is on its way sends only the newest',
    () async {
      viewModel().setBass(3);
      await pumpEventQueue();
      expect(engine.saved, hasLength(1));
      expect(engine.saved.single.sound.bassDb, 3);
      expect(engine.saved.single.sound.preset, OutputSound.customPreset);

      for (final db in [3.5, 4.0, 4.5, 5.0, 5.5]) {
        viewModel().setBass(db);
      }
      await pumpEventQueue();
      expect(engine.saved, hasLength(3), reason: 'the first of the burst, then the newest');
      expect(engine.saved.last.sound.bassDb, 5.5);
      expect(page().selectedOutput!.sound.bassDb, 5.5);
    },
  );

  test('an unchanged value sends nothing', () async {
    viewModel().choosePreset('vocal');
    viewModel().setBass(0.4);
    await pumpEventQueue();
    expect(engine.saved, isEmpty);
  });

  test('when music moves to another output, the page follows it from the playing one', () async {
    engine.playOn(SoundOutput.wiredId);
    await pumpEventQueue();
    expect(page().sound!.activeOutputId, SoundOutput.wiredId);
    expect(page().selectedOutputId, SoundOutput.wiredId);

    viewModel().selectOutput(SoundOutput.usbId);
    engine.playOn(SoundOutput.phoneId);
    await pumpEventQueue();
    expect(page().selectedOutputId, SoundOutput.usbId, reason: 'the user was editing USB');
  });

  test('a new device: the page switches to it, announces it once, and can copy settings', () async {
    engine.connect('Buds');
    await pumpEventQueue();
    expect(page().selectedOutputId, 'bt:Buds');
    expect(page().newDeviceNoticeId, 'bt:Buds');
    expect(page().selectedOutput!.isNew, isTrue);
    viewModel().noticeShown();
    expect(page().newDeviceNoticeId, isNull);

    final undo = viewModel().copySettings(fromId: SoundOutput.phoneId, toId: 'bt:Buds')!;
    await pumpEventQueue();
    expect(engine.saved.single.id, 'bt:Buds');
    expect(engine.saved.single.sound, FakeSoundService.phoneDefault);
    expect(page().selectedOutput!.isNew, isFalse);

    await viewModel().undo(undo);
    expect(engine.saved.last.sound, FakeSoundService.flat);
    expect(page().selectedOutput!.sound, FakeSoundService.flat);
  });

  test('a device that is new when the page opens is announced', () async {
    engine.connect('Car');
    final reopened = ProviderContainer(overrides: [soundServiceProvider.overrideWithValue(engine)]);
    addTearDown(reopened.dispose);
    reopened.listen(soundViewModelProvider, (_, _) {});
    await pumpEventQueue();
    expect(reopened.read(soundViewModelProvider).newDeviceNoticeId, 'bt:Car');
  });

  test('forget a device, then Undo brings it back in its old place', () async {
    engine
      ..connect('Old')
      ..connect('New')
      ..playOn(SoundOutput.phoneId);
    await pumpEventQueue();
    viewModel().selectOutput('bt:Old');

    final undo = await viewModel().forgetOutput('bt:Old');
    expect(engine.forgotten, ['bt:Old']);
    expect(page().sound!.outputById('bt:Old'), isNull);
    expect(page().selectedOutputId, SoundOutput.phoneId);

    await viewModel().undo(undo!);
    expect(page().sound!.outputs.map((o) => o.id), [
      SoundOutput.phoneId,
      SoundOutput.wiredId,
      SoundOutput.usbId,
      'bt:New',
      'bt:Old',
    ]);
    expect(page().selectedOutputId, 'bt:Old');
  });

  test('the output that plays now can\'t be forgotten', () async {
    engine.connect('Buds');
    await pumpEventQueue();
    expect(await viewModel().forgetOutput('bt:Buds'), isNull);
    expect(page().sound!.outputById('bt:Buds'), isNotNull);
  });

  test('reset goes back to the starting settings; Undo restores the old ones', () async {
    viewModel().choosePreset('bass');
    await pumpEventQueue();
    final undo = viewModel().resetOutput(SoundOutput.phoneId)!;
    await pumpEventQueue();
    expect(engine.saved.last.sound, FakeSoundService.phoneDefault);
    await viewModel().undo(undo);
    expect(engine.saved.last.sound.preset, 'bass');
    expect(engine.saved, hasLength(3));
  });

  test('points: add selects the new one; remove and Undo; at most 10', () async {
    viewModel().setView(SoundView.advanced);
    expect(viewModel().addPoint(500, 2), isTrue);
    expect(page().selectedPointIndex, 3);
    final undo = viewModel().removePoint(3)!;
    expect(page().selectedOutput!.sound.points, hasLength(3));
    expect(page().selectedPointIndex, isNull);
    await viewModel().undo(undo);
    expect(page().selectedOutput!.sound.points, hasLength(4));
    for (var i = 0; i < 6; i++) {
      viewModel().addPoint(1000.0 + i, 1);
    }
    expect(viewModel().addPoint(50, 1), isFalse);
    expect(page().selectedOutput!.sound.points, hasLength(10));
  });

  test('Lower preamp is offered only when the curve clips', () async {
    expect(viewModel().lowerPreamp(), isNull, reason: 'the Vocal default has Auto on');
    viewModel().setPreamp(0);
    expect(EqMath.clipInfoOf(page().selectedOutput!.sound), isNotNull);
    final undo = viewModel().lowerPreamp()!;
    expect(page().selectedOutput!.sound.preampDb, -4.0);
    expect(EqMath.clipInfoOf(page().selectedOutput!.sound), isNull);
    expect(undo.before.sound.preampDb, 0);
  });

  // Review R2-E09: the Sound page opened on Simple every time, after the user chose Advanced.
  test('the Simple or Advanced choice is kept for the next visit', () async {
    final store = InMemorySettingsStore();
    final engine = FakeSoundService();
    addTearDown(engine.dispose);
    Future<SoundView> visit({SoundView? choose}) async {
      final container = ProviderContainer(
        overrides: [
          soundServiceProvider.overrideWithValue(engine),
          sharedSettingsStoreProvider.overrideWithValue(store),
        ],
      );
      container.listen(soundViewModelProvider, (_, _) {});
      await pumpEventQueue();
      final shown = container.read(soundViewModelProvider).view;
      if (choose != null) container.read(soundViewModelProvider.notifier).setView(choose);
      await pumpEventQueue();
      container.dispose();
      return shown;
    }

    expect(await visit(choose: SoundView.advanced), SoundView.simple);
    expect(await visit(), SoundView.advanced);
    expect(await visit(choose: SoundView.simple), SoundView.advanced);
    expect(await visit(), SoundView.simple);
  });
}
