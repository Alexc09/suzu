import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/playback/speed_pitch_controller.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/data/settings/speed_pitch_store.dart';
import 'package:music_player/data/sound/effects_controller.dart';
import 'package:music_player/data/sound/own_sounds.dart';
import 'package:music_player/platform/fake_effects_service.dart';
import 'package:music_player/platform/providers.dart';

/// Speed, Pitch and Pitch follows speed as a part of the sound in "EQ & FX", next to the user's own.
void main() {
  late InMemorySettingsStore settings;
  late FakeEffectsService service;

  setUp(() {
    settings = InMemorySettingsStore();
    service = FakeEffectsService();
  });

  /// A start of the app on the same saved files.
  Future<ProviderContainer> start() async {
    final c = ProviderContainer(
      overrides: [
        sharedSettingsStoreProvider.overrideWithValue(settings),
        effectsServiceProvider.overrideWithValue(service),
        sendSpeedPitchProvider.overrideWithValue((_) async {}),
      ],
    );
    addTearDown(c.dispose);
    c.listen(effectsSummaryProvider, (_, _) {});
    await pumpEventQueue();
    return c;
  }

  EffectsController effects(ProviderContainer c) => c.read(effectsProvider.notifier);
  SpeedPitch heard(ProviderContainer c) => c.read(speedPitchProvider);
  EffectsSummary summary(ProviderContainer c) => c.read(effectsSummaryProvider);

  Future<ProviderContainer> startWithOwn({double speed = 1, int pitch = 0}) async {
    final c = await start();
    effects(c).setOwnSpeed(speed);
    effects(c).setOwnPitch(pitch);
    await pumpEventQueue();
    return c;
  }

  group('taps', () {
    test('Speed starts at 0.85×, goes off, and comes back with its last value', () async {
      final c = await start();
      effects(c).toggleSpeed();
      expect((heard(c).speed, summary(c).isPlaying), (0.85, true));
      effects(c).setSoundSpeed(1.3);
      effects(c).toggleSpeed();
      expect((heard(c).speed, summary(c).isAnySet), (1, false));
      effects(c).toggleSpeed();
      expect(heard(c).speed, 1.3);
    });

    test('Pitch starts at +2 st; a pitch that followed the speed is not its last value', () async {
      final c = await start();
      effects(c).togglePitch();
      expect(heard(c).pitchHeard, 2);
      effects(c).pickSound('nightcore');
      effects(c).togglePitch();
      expect((heard(c).pitchHeard, heard(c).speed), (0, 1.25), reason: 'the speed stays');
      effects(c).togglePitch();
      expect(heard(c).pitchHeard, 2);
    });

    test(
      'a value of the user\'s own goes into the sound, and nothing changes in the ear',
      () async {
        final c = await startWithOwn(speed: 0.8, pitch: 3);
        expect(summary(c).isAnySet, isFalse);
        effects(c)
          ..toggleSpeed()
          ..togglePitch();
        expect(summary(c).speedPitch, const SoundSpeedPitch(speed: 0.8, pitchSemitones: 3));
        expect((heard(c).speed, heard(c).pitchHeard), (0.8, 3));
      },
    );

    test('an own pitch that follows the own speed brings that speed along', () async {
      final c = await startWithOwn(speed: 0.8);
      effects(c).setOwnPitchFollowsSpeed(isOn: true);
      final before = heard(c).pitchHeard;
      effects(c).togglePitch();
      expect(summary(c).speedPitch, const SoundSpeedPitch(speed: 0.8, pitchFollowsSpeed: true));
      expect(heard(c).pitchHeard, before);
    });

    test('the last values stay over a restart', () async {
      final c = await start();
      effects(c)
        ..setSoundSpeed(1.4)
        ..setSoundPitch(-3)
        ..toggleSpeed()
        ..togglePitch();
      await pumpEventQueue();
      final again = await start();
      effects(again)
        ..toggleSpeed()
        ..togglePitch();
      expect((heard(again).speed, heard(again).pitchHeard), (1.4, -3));
    });
  });

  test('a pitch set by hand ends Pitch follows speed; the switch needs a speed', () async {
    final c = await start();
    effects(c).setSoundPitchFollowsSpeed(isOn: true);
    expect(heard(c), SpeedPitch.normal);
    effects(c)
      ..setSoundSpeed(1.5)
      ..setSoundPitchFollowsSpeed(isOn: true);
    expect(heard(c).pitchHeard, SpeedPitch.recordPitchOf(1.5));
    effects(c).setSoundPitch(1);
    expect(summary(c).speedPitch, const SoundSpeedPitch(speed: 1.5, pitchSemitones: 1));
  });

  group('the user\'s own speed', () {
    test(
      'comes back with the switch, Clear and another sound; Undo takes the sound again',
      () async {
        final c = await startWithOwn(speed: 0.8);
        effects(c).setSoundSpeed(1.5);
        effects(c).setOn(isOn: false);
        expect((heard(c).speed, summary(c).speedPitch.speed), (0.8, 1.5));
        effects(c).setOn(isOn: true);
        expect(heard(c).speed, 1.5);
        final cleared = effects(c).clear();
        expect((heard(c).speed, summary(c).isAnySet), (0.8, false));
        effects(c).putBack(cleared);
        expect((heard(c).speed, summary(c).isPlaying), (1.5, true));
        effects(c).pickSound('cathedral');
        expect(heard(c).speed, 0.8);
        expect(summary(c).speedPitch.isNone, isTrue);
      },
    );

    test('Undo of a sound that was switched off leaves the own speed playing', () async {
      final c = await startWithOwn(speed: 0.8);
      effects(c)
        ..setSoundSpeed(1.5)
        ..setOn(isOn: false);
      effects(c).putBack(effects(c).clear());
      expect((heard(c).speed, summary(c).speedPitch.speed, summary(c).isOff), (0.8, 1.5, true));
    });

    test('1× leaves the sound and stays heard; Clear still brings the own one back', () async {
      final c = await startWithOwn(speed: 0.8);
      effects(c)
        ..toggle(SoundEffect.reverb)
        ..setSoundSpeed(1.5)
        ..setSoundSpeed(1);
      expect((heard(c).speed, summary(c).speedPitch.isNone), (1, true));
      effects(c).clear();
      expect(heard(c).speed, 0.8);
    });

    test('1× is the own speed once nothing else is left of the sound', () async {
      final c = await startWithOwn(speed: 0.8);
      effects(c)
        ..setSoundSpeed(1.5)
        ..setSoundSpeed(1);
      await pumpEventQueue();
      expect(heard(c), SpeedPitch.normal);
      expect(heard(await start()), SpeedPitch.normal);
    });

    test('a drag through the middle does not lose it', () async {
      final c = await startWithOwn(speed: 0.8);
      final before = effects(c).lastSpeed;
      for (final speed in [0.9, 1.0, 1.2]) {
        effects(c).setSoundSpeed(speed, speedBefore: before);
      }
      effects(c).endDrag();
      effects(c).setOn(isOn: false);
      expect(heard(c).speed, 0.8);
    });

    test('changed while the effects are off, the sound keeps its own', () async {
      final c = await startWithOwn(speed: 0.8);
      effects(c)
        ..pickSound('nightcore')
        ..setOn(isOn: false)
        ..setOwnSpeed(0.9);
      expect((heard(c).speed, summary(c).pickedId), (0.9, 'nightcore'));
      effects(c).setOn(isOn: true);
      expect(heard(c).speed, 1.25);
      effects(c).clear();
      expect(heard(c).speed, 0.9);
    });
  });

  group('Pitch follows speed switched off keeps the pitch that is heard', () {
    final record = SpeedPitch.recordPitchOf(0.8);

    test('of a sound: it becomes the sound\'s own pitch, and the user\'s own comes back', () async {
      final c = await startWithOwn(speed: 1.1, pitch: 2);
      effects(c)
        ..pickSound('nightcore')
        ..setSoundSpeed(0.8)
        ..setSoundPitchFollowsSpeed(isOn: false);
      expect((heard(c).speed, heard(c).pitchHeard), (0.8, record));
      expect(summary(c).speedPitch, SoundSpeedPitch(speed: 0.8, pitchSemitones: record));
      effects(c).setSoundSpeed(0.9);
      expect(heard(c).pitchHeard, record);
      effects(c).setSoundPitchFollowsSpeed(isOn: true);
      expect(heard(c).pitchHeard, SpeedPitch.recordPitchOf(0.9));
      effects(c).clear();
      expect(heard(c), const SpeedPitch(speed: 1.1, pitchSemitones: 2));
    });

    test('of a saved own sound: picked again it plays exactly that pitch and is still picked after '
        'a restart', () async {
      final c = await start();
      effects(c)
        ..setSoundSpeed(0.5)
        ..setSoundPitchFollowsSpeed(isOn: true)
        ..setSoundPitchFollowsSpeed(isOn: false);
      c.read(ownSoundActionsProvider).saveNew('Deep');
      final id = summary(c).pickedId!;
      effects(c)
        ..clear()
        ..pickSound(id);
      expect((heard(c).pitchHeard, summary(c).pickedId), (-12, id));
      await pumpEventQueue();
      final again = await start();
      expect((heard(again).pitchHeard, summary(again).pickedId), (-12, id));
    });

    test('of the user, while a sound without a speed plays: also over a pitch the sound had '
        'before', () async {
      final c = await startWithOwn(speed: 0.8);
      effects(c)
        ..toggle(SoundEffect.reverb)
        ..setSoundPitch(2)
        ..setOwnPitchFollowsSpeed(isOn: true)
        ..setOwnPitchFollowsSpeed(isOn: false);
      expect(heard(c), SpeedPitch(speed: 0.8, pitchSemitones: record));
      effects(c).clear();
      expect(heard(c), SpeedPitch(speed: 0.8, pitchSemitones: record));
    });

    test('of the user, while the effects are off: the sound keeps its own pitch', () async {
      final c = await startWithOwn(speed: 0.8);
      effects(c)
        ..setSoundPitch(2)
        ..setOn(isOn: false)
        ..setOwnPitchFollowsSpeed(isOn: true)
        ..setOwnPitchFollowsSpeed(isOn: false);
      expect(heard(c).pitchHeard, record);
      effects(c).setOn(isOn: true);
      expect(heard(c).pitchHeard, 2);
      effects(c).clear();
      expect(heard(c), SpeedPitch(speed: 0.8, pitchSemitones: record));
    });

    test('a pitch that the switch ended does not come back later', () async {
      final c = await start();
      effects(c)
        ..toggle(SoundEffect.reverb)
        ..setSoundSpeed(0.8)
        ..setSoundPitch(2)
        ..setSoundPitchFollowsSpeed(isOn: true)
        ..setSoundSpeed(1)
        ..setOwnSpeed(1.2);
      expect(heard(c), const SpeedPitch(speed: 1.2, pitchSemitones: 0));
    });
  });

  group('the user\'s own Pitch follows speed', () {
    test('switched on while the effects are off leaves the sound its pitch', () async {
      final c = await start();
      effects(c)
        ..setSoundPitch(2)
        ..setOn(isOn: false)
        ..setOwnPitchFollowsSpeed(isOn: true);
      await pumpEventQueue();
      final again = await start();
      expect(heard(again).pitchFollowsSpeed, isTrue);
      expect(summary(again).speedPitch, const SoundSpeedPitch(pitchSemitones: 2));
      effects(again).setOn(isOn: true);
      expect(heard(again).pitchHeard, 2);
      effects(again).clear();
      expect(heard(again), const SpeedPitch(speed: 1, pitchSemitones: 0, pitchFollowsSpeed: true));
    });

    test('also the pitch of a sound saved without a switch of its own', () async {
      settings = InMemorySettingsStore({
        SpeedPitchStore.speedKey: 1,
        SpeedPitchStore.pitchSemitonesKey: 0,
        SpeedPitchStore.ownPitchKey: 0,
        SpeedPitchStore.lentPitchKey: 2,
      });
      final c = await start();
      effects(c).setOwnPitchFollowsSpeed(isOn: true);
      expect(summary(c).speedPitch, const SoundSpeedPitch(pitchSemitones: 2));
    });

    test('switched on between Clear and its Undo: the pitch comes back', () async {
      final c = await start();
      effects(c).setSoundPitch(2);
      final cleared = effects(c).clear();
      effects(c)
        ..setOwnPitchFollowsSpeed(isOn: true)
        ..putBack(cleared);
      expect((heard(c).pitchHeard, summary(c).isPlaying), (2, true));
      effects(c).clear();
      expect(heard(c).pitchFollowsSpeed, isTrue);
    });

    test('goes back to how the user had it as soon as they set a speed of their own', () async {
      final c = await start();
      effects(c)
        ..pickSound('slowed')
        ..setSoundSpeed(1)
        ..setOwnSpeed(1.25);
      const own = SpeedPitch(speed: 1.25, pitchSemitones: 0);
      expect(heard(c), own);
      effects(c).clear();
      expect(heard(c), own);
    });

    test('the other way round: it is on again', () async {
      final c = await startWithOwn(speed: 0.8);
      effects(c)
        ..setOwnPitchFollowsSpeed(isOn: true)
        ..toggle(SoundEffect.reverb)
        ..setSoundPitch(2)
        ..setSoundPitch(0)
        ..setOwnSpeed(0.75);
      const own = SpeedPitch(speed: 0.75, pitchSemitones: 0, pitchFollowsSpeed: true);
      expect(heard(c), own);
      effects(c).clear();
      expect(heard(c), own);
    });

    test('waits while the user sets a pitch, which would not be heard with it on', () async {
      final c = await startWithOwn(speed: 0.8);
      effects(c)
        ..setOwnPitchFollowsSpeed(isOn: true)
        ..toggle(SoundEffect.reverb)
        ..setSoundPitch(2)
        ..setSoundPitch(0)
        ..setOwnPitch(5);
      expect(heard(c).pitchHeard, 5);
      effects(c).clear();
      expect(heard(c), const SpeedPitch(speed: 0.8, pitchSemitones: 5, pitchFollowsSpeed: true));
    });
  });

  group('a tap on Pitch while the effects are off and the own pitch follows the own speed', () {
    test('puts the nearest whole pitch beside the speed the sound has', () async {
      final c = await startWithOwn(speed: 1.25);
      effects(c)
        ..setOwnPitchFollowsSpeed(isOn: true)
        ..toggle(SoundEffect.reverb)
        ..setSoundSpeed(0.85)
        ..setSoundPitch(0)
        ..setOn(isOn: false)
        ..togglePitch();
      // 1.25× plays at +3.9 st.
      expect(summary(c).speedPitch, const SoundSpeedPitch(speed: 0.85, pitchSemitones: 4));
      expect((heard(c).speed, heard(c).pitchHeard), (0.85, 4));
    });

    test('brings the own speed and the switch along when the sound has no speed', () async {
      final c = await startWithOwn(speed: 0.8);
      effects(c)
        ..setOwnPitchFollowsSpeed(isOn: true)
        ..toggle(SoundEffect.reverb)
        ..setSoundPitch(2)
        ..setSoundPitch(0)
        ..setOn(isOn: false)
        ..togglePitch();
      expect(summary(c).speedPitch, const SoundSpeedPitch(speed: 0.8, pitchFollowsSpeed: true));
      expect(heard(c).pitchHeard, SpeedPitch.recordPitchOf(0.8));
    });
  });

  group('the switch of the bar', () {
    test('any value switches the effects on; taking one out leaves them off', () async {
      final c = await start();
      effects(c)
        ..setSoundSpeed(1.5)
        ..setSoundPitch(2)
        ..setOn(isOn: false)
        ..toggleSpeed();
      expect((service.effects.isOn, heard(c).pitchHeard), (false, 0));
      expect(summary(c).speedPitch, const SoundSpeedPitch(pitchSemitones: 2));
      effects(c).setSoundSpeed(1.2);
      expect(service.effects.isOn, isTrue);
      expect((heard(c).speed, heard(c).pitchHeard), (1.2, 2));
    });

    test('a drag to the middle of a tile that is off changes nothing', () async {
      final c = await startWithOwn(speed: 0.8);
      effects(c)
        ..pickSound('cathedral')
        ..setOn(isOn: false)
        ..setSoundSpeed(1);
      expect((heard(c).speed, summary(c).pickedId), (0.8, 'cathedral'));
    });
  });

  group('restart', () {
    for (final isOn in [true, false]) {
      test('a sound that is only a speed, switched ${isOn ? 'on' : 'off'}', () async {
        final c = await startWithOwn(speed: 0.8);
        effects(c)
          ..setSoundSpeed(1.5)
          ..setOn(isOn: isOn);
        await pumpEventQueue();
        final again = await start();
        expect(heard(again).speed, isOn ? 1.5 : 0.8);
        expect((summary(again).speedPitch.speed, summary(again).isOn), (1.5, isOn));
        effects(again).clear();
        expect(heard(again).speed, 0.8);
      });
    }

    test('closed between two saves: the service\'s switch decides which speed plays', () async {
      final c = await startWithOwn(speed: 0.8);
      effects(c).setSoundSpeed(1.5);
      await pumpEventQueue();
      service.effects = service.effects.copyWith(isOn: false);
      expect(heard(await start()).speed, 0.8);
    });

    test('a pick whose speed was changed is no pick after a restart either', () async {
      final c = await start();
      effects(c).pickSound('nightcore');
      await pumpEventQueue();
      expect(summary(await start()).pickedId, 'nightcore');
      // Its speed changed, and the app closed before the pick was saved.
      await c.read(speedPitchProvider.notifier).change(heard(c).withSoundSpeed(1.4));
      final again = await start();
      expect((summary(again).pickedId, heard(again).speed), (null, 1.4));
    });

    test('a restored backup replaces the sound and the speed while the app runs', () async {
      final other = await startWithOwn(speed: 0.9);
      effects(other).setSoundSpeed(1.5);
      await pumpEventQueue();
      final saved = service.effects;
      effects(other).clear();
      final c = await startWithOwn(speed: 0.7);
      effects(c).pickSound('nightcore');
      await pumpEventQueue();

      await c
          .read(speedPitchStoreProvider)
          .save(
            const SpeedPitch(
              speed: 0.9,
              pitchSemitones: 0,
            ).lentTo(const SoundSpeedPitch(speed: 1.5)).withLoansPlaying(true),
          );
      service.effects = saved;
      c.invalidate(speedPitchProvider);
      await effects(c).reloadSaved();
      await pumpEventQueue();
      expect((heard(c).speed, summary(c).pickedId), (1.5, null));
      effects(c).clear();
      expect(heard(c).speed, 0.9);
    });
  });
}
