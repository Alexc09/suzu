import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/backup/backup_document.dart';
import 'package:music_player/data/backup/backup_providers.dart';
import 'package:music_player/data/playback/speed_pitch_controller.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/effects_store.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/data/sound/effects_controller.dart';
import 'package:music_player/data/sound/own_sounds.dart';
import 'package:music_player/features/settings/backup/backup_wiring.dart';
import 'package:music_player/features/settings/backup/restore_actions.dart';
import 'package:music_player/features/settings/settings_ports.dart';
import 'package:music_player/platform/fake_backup_folder_service.dart';
import 'package:music_player/platform/fake_effects_service.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';

import '../../../data/test_kit.dart';

/// As in Kotlin, the effects are in the sound settings: a backup takes them along, and a restore
/// replaces them (off when it has none).
class _SoundWithEffects extends FakeSoundService {
  _SoundWithEffects(this._service);

  final FakeEffectsService _service;

  @override
  Future<Map<String, Object?>> exportSettings() async => {
    ...await super.exportSettings(),
    'effects': _service.effects,
  };

  @override
  Future<void> importSettings(Map<String, Object?> settings) async {
    await super.importSettings(settings);
    _service.effects = settings['effects'] as SoundEffects? ?? const SoundEffects();
  }
}

/// One phone with the app open.
class _Phone {
  _Phone() {
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        sharedSettingsStoreProvider.overrideWithValue(InMemorySettingsStore()),
        backupFolderServiceProvider.overrideWithValue(FakeBackupFolderService()),
        soundServiceProvider.overrideWithValue(_SoundWithEffects(service)),
        effectsServiceProvider.overrideWithValue(service),
        backupBackgroundRunnerProvider.overrideWithValue(<R>(work) async => await work()),
        sendSpeedPitchProvider.overrideWithValue((value) async => played = value),
        // As lib/app does.
        settingsRestoredProvider.overrideWith(
          (ref) =>
              () => ref.read(effectsProvider.notifier).reloadSaved(),
        ),
      ],
    );
    container.listen(effectsSummaryProvider, (_, _) {});
  }

  final db = inMemoryDatabase();
  final service = FakeEffectsService();
  late final ProviderContainer container;

  /// The speed and pitch the player has.
  SpeedPitch played = SpeedPitch.normal;

  EffectsController get effects => container.read(effectsProvider.notifier);
  EffectsState get state => container.read(effectsProvider);

  List<String> get names => [for (final sound in container.read(ownSoundsProvider).all) sound.name];
  String? nameOf(String? id) => container.read(ownSoundsProvider).byId(id)?.name;

  /// What plays, what the sheet shows as set, and the sound it names.
  ({int reverb, bool isOn, double speed, String? picked, String? startedFrom}) get heard {
    expect(state.effects, service.effects, reason: 'the sheet shows what plays');
    expect(container.read(speedPitchProvider).speed, played.speed);
    return (
      reverb: service.effects.reverb,
      isOn: service.effects.isOn,
      speed: played.speed,
      picked: nameOf(state.pickedId),
      startedFrom: nameOf(state.startedFromId),
    );
  }

  /// Saves and picks a sound of its own.
  Future<void> save(String name, {required int reverb, required double speed}) async {
    await pumpEventQueue();
    effects
      ..setAmount(SoundEffect.reverb, reverb)
      ..setSoundSpeed(speed);
    container.read(ownSoundActionsProvider).saveNew(name);
    await pumpEventQueue();
  }

  Future<BackupDocument> backUp() => container.read(backupServiceProvider).snapshot();

  /// Restores [backup]; the answer undoes it.
  Future<Future<void> Function()> restore(BackupDocument backup) async {
    final actions = container.read(restoreActionsProvider);
    final outcome = await actions.restore(backup);
    await pumpEventQueue();
    return () async {
      await actions.undo(outcome);
      await pumpEventQueue();
    };
  }

  Future<void> close() async {
    container.dispose();
    await db.close();
  }
}

BackupDocument _withSettings(
  BackupDocument backup,
  Map<String, Object?> Function(Map<String, Object?> settings) change,
) => BackupDocument(
  createdAt: backup.createdAt,
  settings: change({...backup.settings!}),
  soundSettings: backup.soundSettings,
);

/// A restore while one of "Your sounds" is in use: what plays and what "EQ & FX" says agree after it
/// and after Undo.
void main() {
  late _Phone phone;
  late _Phone other;

  setUp(() async {
    phone = _Phone();
    other = _Phone();
    await phone.save('Gym', reverb: 40, speed: 1.2);
    await other.save('Train', reverb: 70, speed: 0.8);
  });
  tearDown(() async {
    await phone.close();
    await other.close();
  });

  const gym = (reverb: 40, isOn: true, speed: 1.2, picked: 'Gym', startedFrom: null);
  const train = (reverb: 70, isOn: true, speed: 0.8, picked: 'Train', startedFrom: null);

  test('a picked sound makes way for the backup\'s, and Undo picks it again', () async {
    expect(phone.heard, gym);
    final undo = await phone.restore(await other.backUp());
    expect((phone.heard, phone.names.join()), (train, 'Train'));
    await undo();
    expect((phone.heard, phone.names.join()), (gym, 'Gym'));
  });

  test('with the effects off on either side the sound waits, at the user\'s own speed', () async {
    const trainOff = (reverb: 70, isOn: false, speed: 1.0, picked: 'Train', startedFrom: null);
    const gymOff = (reverb: 40, isOn: false, speed: 1.0, picked: 'Gym', startedFrom: null);
    other.effects.setOn(isOn: false);
    await pumpEventQueue();
    final undo = await phone.restore(await other.backUp());
    expect(phone.heard, trainOff);
    phone.effects.setOn(isOn: true);
    await pumpEventQueue();
    expect(phone.heard, train);
    await undo();
    expect(phone.heard, gym);

    phone.effects.setOn(isOn: false);
    other.effects.setOn(isOn: true);
    await pumpEventQueue();
    final undoOff = await phone.restore(await other.backUp());
    expect(phone.heard, train);
    await undoOff();
    expect(phone.heard, gymOff);
  });

  test('a sound that was changed comes back as changed, on both sides', () async {
    phone.effects.setAmount(SoundEffect.reverb, 45);
    other.effects.setAmount(SoundEffect.reverb, 75);
    await pumpEventQueue();
    final undo = await phone.restore(await other.backUp());
    expect(phone.heard, (reverb: 75, isOn: true, speed: 0.8, picked: null, startedFrom: 'Train'));
    await undo();
    expect(phone.heard, (reverb: 45, isOn: true, speed: 1.2, picked: null, startedFrom: 'Gym'));
  });

  for (final isOn in [true, false]) {
    test(
      'an old backup takes the sound out of the ear (effects on: $isOn), not out of Your sounds',
      () async {
        phone.effects.setOn(isOn: isOn);
        await pumpEventQueue();
        final before = phone.heard;
        final undo = await phone.restore(
          BackupDocument(
            createdAt: DateTime.utc(2026, 11),
            settings: const {'themeMode': 'dark'},
            soundSettings: const {'version': 1, 'outputs': <Object?>[]},
          ),
        );
        expect(phone.heard, (reverb: 0, isOn: false, speed: 1.0, picked: null, startedFrom: null));
        expect(phone.names, ['Gym']);
        // The sound that stayed still works.
        phone.effects.pickSound(phone.container.read(ownSoundsProvider).all.single.id);
        await pumpEventQueue();
        expect(phone.heard, gym);
        await undo();
        expect((phone.heard, phone.names.join()), (before, 'Gym'));
      },
    );
  }

  for (final isChanged in [false, true]) {
    for (final isOn in [true, false]) {
      test('the backup\'s sound in use is one this version can\'t read '
          '(changed: $isChanged, effects on: $isOn): it plays without a name', () async {
        if (isChanged) other.effects.setAmount(SoundEffect.reverb, 75);
        other.effects.setOn(isOn: isOn);
        await pumpEventQueue();
        final entries = [
          {'version': 99, 'id': other.state.sourceId, 'name': 'Train'},
          'broken',
        ];
        final undo = await phone.restore(
          _withSettings(
            await other.backUp(),
            (settings) => settings..[EffectsStore.ownSoundsKey] = entries,
          ),
        );
        expect(phone.heard, (
          reverb: isChanged ? 75 : 70,
          isOn: isOn,
          speed: isOn ? 0.8 : 1.0,
          picked: null,
          startedFrom: null,
        ));
        expect(phone.state.sourceId, isNull);
        expect(phone.names, isEmpty);
        expect(phone.container.read(ownSoundsProvider).unread, entries);
        // It still belongs to EQ & FX: Clear gives the user's own speed back.
        phone.effects.clear();
        await pumpEventQueue();
        expect(phone.played.speed, 1.0);
        await undo();
        expect((phone.heard, phone.names.join()), (gym, 'Gym'));
      });
    }
  }
}
