import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart' show Locale;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/playback/speed_pitch_controller.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/data/settings/effects_store.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/data/settings/speed_pitch_store.dart';
import 'package:music_player/data/sound/effects_controller.dart';
import 'package:music_player/platform/fake_effects_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/shared/effects/effects_wording.dart';

/// The sheet "EQ & FX" (design §1j): tiles, ready-made sounds, the switch, Clear, and above all the
/// user's own speed and pitch coming back.
void main() {
  late InMemorySettingsStore settings;
  late FakeEffectsService service;
  late List<SpeedPitch> sent;

  setUp(() {
    settings = InMemorySettingsStore();
    service = FakeEffectsService();
    sent = [];
  });

  /// A start of the app on the same saved files.
  Future<ProviderContainer> start({Tuning? tuning}) async {
    final c = ProviderContainer(
      overrides: [
        if (tuning != null) tuningProvider.overrideWithValue(tuning),
        sharedSettingsStoreProvider.overrideWithValue(settings),
        effectsServiceProvider.overrideWithValue(service),
        sendSpeedPitchProvider.overrideWithValue((value) async => sent.add(value)),
      ],
    );
    addTearDown(c.dispose);
    c.listen(effectsSummaryProvider, (_, _) {});
    await pumpEventQueue();
    return c;
  }

  EffectsController effects(ProviderContainer c) => c.read(effectsProvider.notifier);
  SpeedPitch speed(ProviderContainer c) => c.read(speedPitchProvider);
  const own = SpeedPitch(speed: 1.25, pitchSemitones: 1);
  // Like a record: 12 × log2(0.85) semitones.
  final slowed = SpeedPitch(speed: 0.85, pitchSemitones: SpeedPitch.recordPitchOf(0.85));

  Future<ProviderContainer> startWithOwnSpeed() async {
    final c = await start();
    await c.read(speedPitchProvider.notifier).setSpeed(own.speed);
    await c.read(speedPitchProvider.notifier).setPitch(own.pitchSemitones.round());
    return c;
  }

  /// What is heard: the record pitch of a lent Pitch follows speed is the same as the one set here.
  bool plays(ProviderContainer c, SpeedPitch value) =>
      speed(c).speed == value.speed && speed(c).pitchHeard == value.pitchHeard;

  group('tiles', () {
    test('a tap switches on with the start amount, off, and on with the last amount', () async {
      final c = await start();
      effects(c).toggle(SoundEffect.delay);
      expect(service.effects, const SoundEffects(isOn: true, delay: 30));
      effects(c).setAmount(SoundEffect.delay, 63);
      expect(service.effects.delay, 65, reason: 'steps of 5');
      effects(c).toggle(SoundEffect.delay);
      expect(service.effects.delay, 0);
      effects(c).toggle(SoundEffect.delay);
      expect(service.effects.delay, 65);
    });

    test('a drag down to 0 leaves the amount from before the drag for the next tap', () async {
      final c = await start();
      effects(c).setAmount(SoundEffect.chorus, 50);
      final before = effects(c).lastAmountOf(SoundEffect.chorus);
      for (final amount in [40, 20, 5, 0]) {
        effects(c).setAmount(SoundEffect.chorus, amount, amountBefore: before);
      }
      effects(c).toggle(SoundEffect.chorus);
      expect(service.effects.chorus, 50);
    });

    test('every change is sent at once, without waiting for the one before', () async {
      final slow = _NeverAnsweringEffects();
      service = slow;
      final c = await start();
      for (final amount in [10, 15, 20]) {
        effects(c).setAmount(SoundEffect.lofi, amount);
      }
      expect([for (final e in slow.saved) e.lofi], [10, 15, 20]);
    });

    test('the last amounts of switched-off effects stay over a restart', () async {
      var c = await start();
      effects(c).setAmount(SoundEffect.flanger, 70);
      effects(c).toggle(SoundEffect.flanger);
      await pumpEventQueue();
      c.dispose();
      c = await start();
      effects(c).toggle(SoundEffect.flanger);
      expect(service.effects.flanger, 70);
    });
  });

  group('each effect\'s own settings', () {
    test(
      'a setting snaps to its step, is sent and saved, and the standard value is none',
      () async {
        final c = await start();
        effects(c).setSetting(EffectSetting.reverbDecay, 6.04);
        await pumpEventQueue();
        expect(service.effects.settings, {EffectSetting.reverbDecay: 6.0});
        expect(effects(c).settingOf(EffectSetting.reverbDecay), 6.0);
        expect(c.read(effectsProvider).hasOwnSettings(SoundEffect.reverb), isTrue);
        expect(c.read(effectsProvider).hasOwnSettings(SoundEffect.delay), isFalse);

        effects(c).setSetting(EffectSetting.reverbDecay, 1.2); // the stage's own
        await pumpEventQueue();
        expect(service.effects.settings, isEmpty);
        expect(c.read(effectsProvider).hasOwnSettings(SoundEffect.reverb), isFalse);
      },
    );

    test('settings change while the effect is off, and wait for it', () async {
      final c = await start();
      effects(c).setSetting(EffectSetting.lofiCrackle, 40);
      await pumpEventQueue();
      expect(service.effects.lofi, 0);
      expect(service.effects.settings, {EffectSetting.lofiCrackle: 40.0});
      effects(c).toggle(SoundEffect.lofi);
      await pumpEventQueue();
      expect(service.effects.lofi, 50);
      expect(service.effects.settings, {EffectSetting.lofiCrackle: 40.0});
    });

    test(
      'another room starts the reverb\'s settings again from its own; the others stay',
      () async {
        final c = await start();
        effects(c).setSetting(EffectSetting.reverbSize, 70);
        effects(c).setSetting(EffectSetting.delayFeedback, 60);
        effects(c).setRoom(ReverbRoom.hall);
        await pumpEventQueue();
        expect(service.effects.settings, {EffectSetting.delayFeedback: 60.0});
        expect(effects(c).settingOf(EffectSetting.reverbSize), 85);
        expect(effects(c).settingOf(EffectSetting.reverbPreDelay), 45);
      },
    );

    test('Standard sound puts one effect\'s settings back and keeps its amount', () async {
      final c = await start();
      effects(c).setAmount(SoundEffect.chorus, 60);
      effects(c).setSetting(EffectSetting.chorusRate, 1.5);
      effects(c).setSetting(EffectSetting.chorusDepth, 90);
      effects(c).setSetting(EffectSetting.flangerDepth, 20);
      effects(c).resetSettings(SoundEffect.chorus);
      await pumpEventQueue();
      expect(service.effects.chorus, 60);
      expect(service.effects.settings, {EffectSetting.flangerDepth: 20.0});
    });

    test(
      'a ready-made sound and Clear set every setting back; Undo of Clear brings them',
      () async {
        final c = await start();
        effects(c).setSetting(EffectSetting.delayPingPong, 1);
        effects(c).setSetting(EffectSetting.vocalsCut, 24);
        effects(c).pickSound('lofi');
        await pumpEventQueue();
        expect(service.effects.settings, {
          EffectSetting.lofiCutoff: 20.0,
          EffectSetting.lofiWowFlutter: 35.0,
          EffectSetting.lofiCrackle: 25.0,
          EffectSetting.lofiHiss: 10.0,
          EffectSetting.lofiDrive: 0.0,
          EffectSetting.compressorThreshold: -21.0,
          EffectSetting.compressorRatio: 2.0,
          EffectSetting.compressorAttack: 30.0,
          EffectSetting.compressorRelease: 300.0,
        }, reason: 'its own only');

        effects(c).setSetting(EffectSetting.lofiHiss, 30);
        final cleared = effects(c).clear();
        await pumpEventQueue();
        expect(service.effects.settings, isEmpty);
        effects(c).putBack(cleared);
        await pumpEventQueue();
        expect(service.effects.settings, {
          EffectSetting.lofiCutoff: 20.0,
          EffectSetting.lofiWowFlutter: 35.0,
          EffectSetting.lofiCrackle: 25.0,
          EffectSetting.lofiDrive: 0.0,
          EffectSetting.lofiHiss: 30.0,
          EffectSetting.compressorThreshold: -21.0,
          EffectSetting.compressorRatio: 2.0,
          EffectSetting.compressorAttack: 30.0,
          EffectSetting.compressorRelease: 300.0,
        });
      },
    );

    test('a setting un-picks the ready-made sound only if its effect is on', () async {
      final c = await start();
      effects(c).pickSound('lofi');
      effects(c).setSetting(EffectSetting.reverbDecay, 5);
      await pumpEventQueue();
      expect(c.read(effectsSummaryProvider).pickedId, 'lofi');
      effects(c).setSetting(EffectSetting.lofiCutoff, 80);
      await pumpEventQueue();
      expect(c.read(effectsSummaryProvider).pickedId, isNull);
    });

    test(
      'kept over a restart, with the picked sound when only an effect that is off differs',
      () async {
        final c = await start();
        effects(c).pickSound('singAlong');
        effects(c).setSetting(EffectSetting.delayTone, 80);
        await pumpEventQueue();
        c.dispose();
        final again = await start();
        expect(again.read(effectsProvider).effects.settings, {
          EffectSetting.vocalsBand: 2.0,
          EffectSetting.delayTone: 80.0,
        });
        expect(again.read(effectsSummaryProvider).pickedId, 'singAlong');
      },
    );
  });

  group('compressor, 8D, filter and phaser', () {
    test('each switches on with its start amount and is sent', () async {
      final c = await start();
      for (final effect in [
        SoundEffect.compressor,
        SoundEffect.eightD,
        SoundEffect.filter,
        SoundEffect.phaser,
      ]) {
        effects(c).toggle(effect);
      }
      await pumpEventQueue();
      expect(
        service.effects,
        const SoundEffects(isOn: true, compressor: 50, eightD: 70, filter: 50, phaser: 40),
      );
    });

    test('their settings snap, Standard sound puts one effect back, Clear and Undo', () async {
      final c = await start();
      effects(c).setAmount(SoundEffect.filter, 70);
      effects(c).setAmount(SoundEffect.phaser, 40);
      effects(c).setSetting(EffectSetting.filterResonance, 35.4);
      effects(c).setSetting(EffectSetting.filterType, 1);
      effects(c).setSetting(EffectSetting.phaserStages, 7.2);
      effects(c).setSetting(EffectSetting.compressorRatio, 6.2);
      effects(c).setSetting(EffectSetting.eightDRate, 0.15); // its standard: none
      await pumpEventQueue();
      expect(service.effects.settings, {
        EffectSetting.filterResonance: 35.0,
        EffectSetting.filterType: 1.0,
        EffectSetting.phaserStages: 8.0,
        EffectSetting.compressorRatio: 6.0,
      });

      effects(c).resetSettings(SoundEffect.filter);
      await pumpEventQueue();
      expect(service.effects.filter, 70);
      expect(service.effects.settings, {
        EffectSetting.phaserStages: 8.0,
        EffectSetting.compressorRatio: 6.0,
      });

      final cleared = effects(c).clear();
      await pumpEventQueue();
      expect([service.effects.filter, service.effects.phaser], [0, 0]);
      expect(service.effects.settings, isEmpty);
      effects(c).putBack(cleared);
      await pumpEventQueue();
      expect([service.effects.filter, service.effects.phaser], [70, 40]);
      expect(service.effects.settings[EffectSetting.phaserStages], 8.0);
    });

    test('a ready-made sound in the file can set them and their knobs', () async {
      final parsed = Tuning.parse('''
        {"version": 1, "effects": {"readyMade": [{"id": "dreamy", "eightD": 100, "phaser": 30,
          "settings": {"eightDSync": 1, "eightDBeats": 8, "phaserSpread": 80}}]}}''');
      expect(parsed.problems, isNot(contains(startsWith('effects.readyMade'))));
      final c = await start(tuning: parsed.tuning);
      effects(c).setSetting(EffectSetting.compressorThreshold, -30);
      effects(c).pickSound('dreamy');
      await pumpEventQueue();
      expect(
        service.effects,
        const SoundEffects(
          isOn: true,
          eightD: 100,
          phaser: 30,
          settings: {
            EffectSetting.eightDSync: 1,
            EffectSetting.eightDBeats: 8,
            EffectSetting.phaserSpread: 80,
          },
        ),
        reason: 'the compressor\'s own threshold goes back to the standard',
      );
      expect(c.read(effectsSummaryProvider).effects, [SoundEffect.eightD, SoundEffect.phaser]);
    });

    test('a knob of a new effect the sound leaves off falls back to the built-in list', () {
      final parsed = Tuning.parse(
        '''
        {"version": 1, "effects": {"readyMade": [{"id": "lofi", "lofi": 60, "settings": {"filterCutoff": 400}}]}}''',
      );
      expect(parsed.tuning.effects.readyMade, const EffectsTuning().readyMade);
    });

    test('their last amounts stay over a restart', () async {
      var c = await start();
      effects(c).setAmount(SoundEffect.compressor, 80);
      effects(c).toggle(SoundEffect.compressor);
      await pumpEventQueue();
      c.dispose();
      c = await start();
      effects(c).toggle(SoundEffect.compressor);
      expect(service.effects.compressor, 80);
    });
  });

  group('Slowed + reverb gives the user\'s own speed and pitch back', () {
    test('picked, it plays slowed; switched off, the own ones; on again, slowed', () async {
      final c = await startWithOwnSpeed();
      effects(c).pickSound('slowed');
      await pumpEventQueue();
      expect(plays(c, slowed), isTrue);
      expect(service.effects, _designed['slowed']!.effects);
      expect(c.read(effectsSummaryProvider).pickedId, 'slowed');

      effects(c).setOn(isOn: false);
      await pumpEventQueue();
      expect(plays(c, own), isTrue);
      expect(service.effects.isOn, isFalse);

      effects(c).setOn(isOn: true);
      await pumpEventQueue();
      expect(plays(c, slowed), isTrue);
    });

    test('Clear gives them back, and Undo takes them again', () async {
      final c = await startWithOwnSpeed();
      effects(c).pickSound('slowed');
      await pumpEventQueue();
      final cleared = effects(c).clear();
      await pumpEventQueue();
      expect(plays(c, own), isTrue);
      expect(c.read(effectsSummaryProvider).isAnySet, isFalse);

      effects(c).putBack(cleared);
      await pumpEventQueue();
      expect(plays(c, slowed), isTrue);
      expect(c.read(effectsSummaryProvider).pickedId, 'slowed');
    });

    test('another sound, or a second tap on the chip, gives them back', () async {
      final c = await startWithOwnSpeed();
      effects(c).pickSound('slowed');
      await pumpEventQueue();
      effects(c).pickSound('lofi');
      await pumpEventQueue();
      expect(plays(c, own), isTrue);
      expect(service.effects, _designed['lofi']!.effects);

      effects(c).pickSound('slowed');
      await pumpEventQueue();
      effects(c).pickSound('slowed');
      await pumpEventQueue();
      expect(plays(c, own), isTrue);
      expect(service.effects.reverb, 0);
    });

    test('a speed set meanwhile changes the sound and un-picks the chip; the own one still comes '
        'back', () async {
      final c = await startWithOwnSpeed();
      effects(c).pickSound('slowed');
      await pumpEventQueue();
      effects(c).setSoundSpeed(1.5);
      expect(c.read(effectsSummaryProvider).pickedId, isNull);
      expect(
        c.read(effectsSummaryProvider).speedPitch,
        const SoundSpeedPitch(speed: 1.5, pitchFollowsSpeed: true),
      );
      effects(c).setOn(isOn: false);
      await pumpEventQueue();
      expect(plays(c, own), isTrue);
      effects(c).clear();
      await pumpEventQueue();
      expect(plays(c, own), isTrue);
    });

    test('also when the app was closed in between, while on and while off', () async {
      var c = await startWithOwnSpeed();
      effects(c).pickSound('slowed');
      await pumpEventQueue();
      c.dispose();

      c = await start();
      expect(plays(c, slowed), isTrue);
      expect(c.read(effectsSummaryProvider).pickedId, 'slowed');
      effects(c).setOn(isOn: false);
      await pumpEventQueue();
      expect(plays(c, own), isTrue);
      c.dispose();

      c = await start();
      expect(plays(c, own), isTrue);
      expect(c.read(effectsSummaryProvider).isOff, isTrue);
      effects(c).clear();
      await pumpEventQueue();
      expect(plays(c, own), isTrue);
      expect(speed(c).speedLoan, isNull);
    });

    test('a closed app between the two writes plays what the effects say', () async {
      var c = await startWithOwnSpeed();
      effects(c).pickSound('slowed');
      await pumpEventQueue();
      c.dispose();
      // The playback service saved "off", the app had no time to give the speed back.
      service.effects = service.effects.copyWith(isOn: false);
      c = await start();
      expect(plays(c, own), isTrue);
    });
  });

  test(
    'restored waits for the saved effects, also when a second read replaces the first',
    () async {
      final slow = _SlowEffectsService();
      service = slow;
      final c = await start();
      var isRestored = false;
      unawaited(effects(c).restored.then((_) => isRestored = true));
      unawaited(effects(c).reloadSaved());
      await pumpEventQueue();
      slow.reads[0].complete(const SoundEffects());
      await pumpEventQueue();
      expect(isRestored, isFalse);
      slow.reads[1].complete(const SoundEffects(isOn: true, reverb: 30));
      await pumpEventQueue();
      expect(isRestored, isTrue);
      expect(c.read(isSoundChangedProvider), isTrue);
    },
  );

  test(
    'after a restore it reads the effects again, and drops a pick they no longer match',
    () async {
      final c = await start();
      effects(c).pickSound('singAlong');
      await pumpEventQueue();
      service.effects = const SoundEffects(isOn: true, lowerVocals: 40);
      await effects(c).reloadSaved();
      expect(c.read(effectsProvider).amountOf(SoundEffect.lowerVocals), 40);
      expect(c.read(effectsSummaryProvider).pickedId, isNull);
    },
  );

  test(
    'a restored backup without a ready-made sound plays the backup\'s own speed and pitch',
    () async {
      final c = await start();
      effects(c).pickSound('slowed');
      await pumpEventQueue();
      expect(plays(c, slowed), isTrue);
      // What RestoreActions does after the backup replaced the settings file and the effects.
      settings.saved = {SpeedPitchStore.speedKey: 1.0, SpeedPitchStore.pitchSemitonesKey: 0};
      service.effects = const SoundEffects(isOn: true, delay: 30);
      c
        ..invalidate(keyValueSettingsProvider)
        ..invalidate(speedPitchProvider);
      await effects(c).reloadSaved();
      await pumpEventQueue();
      expect(plays(c, SpeedPitch.normal), isTrue);
      expect(sent.last.speed, 1.0, reason: 'the player plays what the screen shows');
    },
  );

  test('a changed room un-picks only while Reverb is on', () async {
    final c = await start();
    effects(c).pickSound('singAlong');
    effects(c).setRoom(ReverbRoom.smallRoom);
    expect(c.read(effectsSummaryProvider).pickedId, 'singAlong');
    effects(c).pickSound('cathedral');
    effects(c).setRoom(ReverbRoom.stage);
    expect(c.read(effectsSummaryProvider).pickedId, isNull);
  });

  group('the eight ready-made sounds', () {
    for (final MapEntry(key: id, value: designed) in _designed.entries) {
      test(
        '$id: its amounts, room and knobs, every other knob standard, and its speed and pitch',
        () async {
          final c = await startWithOwnSpeed();
          // Knobs of every kind set by hand before: all go back to the standard.
          effects(c).setSetting(EffectSetting.delayTone, 90);
          effects(c).setSetting(EffectSetting.reverbPreDelay, 100);
          effects(c).setSetting(EffectSetting.vocalsBand, 2);
          effects(c).setSetting(EffectSetting.widthMonoBass, 0);
          effects(c).pickSound(id);
          await pumpEventQueue();
          expect(service.effects, designed.effects);
          expect(c.read(effectsSummaryProvider).pickedId, id);
          expect(speed(c).speed, designed.speed ?? own.speed);
          expect(speed(c).pitchHeard, designed.playedPitch ?? own.pitchSemitones);
          expect(speed(c).pitchSemitones, own.pitchSemitones, reason: 'the own pitch is kept');
          for (final effect in SoundEffect.values) {
            expect(
              c.read(effectsProvider).hasOwnSettings(effect),
              designed.effects.settings.keys.any((setting) => setting.effect == effect),
              reason: '${effect.name}: the dot shows for the knobs it set',
            );
          }
          for (final MapEntry(key: setting, :value) in designed.effects.settings.entries) {
            expect(effects(c).settingOf(setting), value, reason: setting.name);
          }

          effects(c).clear();
          await pumpEventQueue();
          expect(plays(c, own), isTrue, reason: 'Clear gives the own speed and pitch back');
        },
      );
    }

    test('the file\'s sounds are the design\'s, in its order', () {
      final sounds = Tuning.parse(
        File(Tuning.assetPath).readAsStringSync(),
      ).tuning.effects.readyMade;
      expect([for (final s in sounds) s.id], _designed.keys);
      expect(sounds, const EffectsTuning().readyMade, reason: 'the built-in list is the same');
      for (final sound in sounds) {
        final designed = _designed[sound.id]!;
        expect(sound.effects, designed.effects.copyWith(isOn: false), reason: sound.id);
        expect(
          [sound.speed, sound.pitchSemitones, sound.pitchFollowsSpeed],
          [designed.speed, designed.pitch, designed.followsSpeed],
          reason: sound.id,
        );
      }
    });

    test(
      'Nightcore lends a faster speed and higher pitch, and gives them back like Slowed',
      () async {
        final c = await startWithOwnSpeed();
        final nightcore = SpeedPitch(speed: 1.25, pitchSemitones: SpeedPitch.recordPitchOf(1.25));
        effects(c).pickSound('nightcore');
        await pumpEventQueue();
        expect(plays(c, nightcore), isTrue);
        effects(c).setOn(isOn: false);
        await pumpEventQueue();
        expect(plays(c, own), isTrue, reason: 'off');
        effects(c).setOn(isOn: true);
        await pumpEventQueue();
        expect(plays(c, nightcore), isTrue);

        final cleared = effects(c).clear();
        await pumpEventQueue();
        expect(plays(c, own), isTrue, reason: 'cleared');
        effects(c).putBack(cleared);
        await pumpEventQueue();
        expect(plays(c, nightcore), isTrue, reason: 'Undo');
        expect(c.read(effectsSummaryProvider).pickedId, 'nightcore');
        expect(service.effects, _designed['nightcore']!.effects);

        effects(c).pickSound('vaporwave');
        await pumpEventQueue();
        expect(
          plays(c, SpeedPitch(speed: 0.75, pitchSemitones: SpeedPitch.recordPitchOf(0.75))),
          isTrue,
        );
        effects(c).pickSound('cathedral');
        await pumpEventQueue();
        expect(plays(c, own), isTrue, reason: 'another sound');
      },
    );

    test('a restart keeps Nightcore picked, with its knobs and its speed', () async {
      var c = await startWithOwnSpeed();
      effects(c).pickSound('nightcore');
      await pumpEventQueue();
      c.dispose();
      c = await start();
      expect(c.read(effectsSummaryProvider).pickedId, 'nightcore');
      expect(c.read(effectsProvider).effects, _designed['nightcore']!.effects);
      expect(
        plays(c, SpeedPitch(speed: 1.25, pitchSemitones: SpeedPitch.recordPitchOf(1.25))),
        isTrue,
      );
      effects(c).pickSound('nightcore');
      await pumpEventQueue();
      expect(plays(c, own), isTrue, reason: 'the own ones survived the restart');
    });

    test(
      'a knob changed on an effect that is on un-picks; the sound and the other dots stay',
      () async {
        final c = await start();
        effects(c).pickSound('cathedral');
        effects(c).setSetting(EffectSetting.reverbDecay, 6);
        await pumpEventQueue();
        expect(c.read(effectsSummaryProvider).pickedId, isNull);
        expect(service.effects.reverb, 65);
        expect(service.effects.settings, {
          EffectSetting.reverbDecay: 6.0,
          EffectSetting.reverbPreDelay: 35.0,
          EffectSetting.reverbHighCut: 3000.0,
          EffectSetting.reverbSize: 100.0,
        });
        expect(c.read(effectsProvider).hasOwnSettings(SoundEffect.reverb), isTrue);
      },
    );

    test('Standard sound on one of its effects un-picks and leaves the others\' knobs', () async {
      final c = await start();
      effects(c).pickSound('dreamy');
      effects(c).resetSettings(SoundEffect.reverb);
      await pumpEventQueue();
      expect(c.read(effectsSummaryProvider).pickedId, isNull);
      expect(c.read(effectsProvider).hasOwnSettings(SoundEffect.reverb), isFalse);
      expect(c.read(effectsProvider).hasOwnSettings(SoundEffect.chorus), isTrue);
      expect(c.read(effectsProvider).hasOwnSettings(SoundEffect.delay), isTrue);
    });

    test('a knob of an effect the sound leaves off keeps the chip', () async {
      final c = await start();
      effects(c).pickSound('cathedral');
      effects(c).setSetting(EffectSetting.flangerFeedback, 70);
      await pumpEventQueue();
      expect(c.read(effectsSummaryProvider).pickedId, 'cathedral');
    });

    test(
      'a restored backup with a sound\'s knobs keeps it picked; one knob off drops the pick',
      () async {
        final c = await start();
        // A backup made on another phone: its effects are Old radio's, and its settings file names it.
        settings.saved = {EffectsStore.pickedKey: 'oldRadio'};
        service.effects = _designed['oldRadio']!.effects;
        c.invalidate(keyValueSettingsProvider);
        await effects(c).reloadSaved();
        expect(c.read(effectsSummaryProvider).pickedId, 'oldRadio');
        expect(c.read(effectsProvider).hasOwnSettings(SoundEffect.lofi), isTrue);

        service.effects = service.effects.copyWith(
          settings: {...service.effects.settings, EffectSetting.lofiHiss: 31},
        );
        await effects(c).reloadSaved();
        expect(c.read(effectsSummaryProvider).pickedId, isNull);
      },
    );

    group('what the bar says for the same set by hand', () {
      final wording = EffectsWording(lookupAppLocalizations(const Locale('en')));

      Future<String> lineAfter(String id, {double? speedByHand, bool removeOwnKnob = true}) async {
        final c = await start();
        effects(c).pickSound(id);
        await pumpEventQueue();
        if (speedByHand != null) effects(c).setSoundSpeed(speedByHand);
        if (removeOwnKnob) effects(c).setSetting(EffectSetting.reverbDecay, 2);
        await pumpEventQueue();
        final state = c.read(effectsProvider);
        final speedPitch = c.read(effectsSummaryProvider).speedPitch;
        final byHand = removeOwnKnob ? state.withSource() : state;
        return wording.names(EffectsSummary.of(byHand, speedPitch, const OwnSounds()));
      }

      test('the speed with its value, and nothing of it once it is back at 1×', () async {
        expect(await lineAfter('nightcore'), 'Speed 1.25×, Reverb');
        expect(await lineAfter('nightcore', speedByHand: 1), 'Reverb');
      });

      test('a pitch that follows the speed is not named', () async {
        expect(await lineAfter('slowed'), 'Speed 0.85×, Reverb, Filter');
        expect(
          await lineAfter('vaporwave', speedByHand: 1.1),
          'Speed 1.1×, Reverb, Delay, Chorus, Lo-fi',
        );
      });

      test('picked, the sound\'s own name', () async {
        expect(await lineAfter('oldRadio', removeOwnKnob: false), 'Old radio');
      });
    });
  });

  group('tuning', () {
    test('the built-in sounds are the ones the app has names for', () {
      final sounds = const Tuning().effects.readyMade;
      expect([for (final s in sounds) s.id], EffectsTuning.readyMadeIds);
    });

    String withSound(String sound) =>
        '{"version": 1, "effects": {"readyMade": [$sound, {"id": "lofi", "lofi": 60}]}}';

    for (final (why, sound) in [
      ('an unknown knob', '{"id": "cathedral", "reverb": 55, "settings": {"reverbEcho": 3}}'),
      (
        'a knob above its range',
        '{"id": "cathedral", "reverb": 55, "settings": {"reverbDecay": 9}}',
      ),
      ('a knob below its range', '{"id": "dreamy", "delay": 30, "settings": {"delayFeedback": 2}}'),
      (
        'a knob that is not a number',
        '{"id": "dreamy", "delay": 30, "settings": {"delayPingPong": true}}',
      ),
      (
        'a knob of an effect it leaves off',
        '{"id": "oldRadio", "lofi": 70, "settings": {"chorusRate": 1}}',
      ),
      ('settings that are not an object', '{"id": "oldRadio", "lofi": 70, "settings": [1]}'),
      ('a record pitch without a speed', '{"id": "slowed", "pitchFollowsSpeed": true}'),
      (
        'a record pitch and a pitch of its own',
        '{"id": "slowed", "speed": 0.85, "pitchSemitones": -3, "pitchFollowsSpeed": true}',
      ),
      (
        'a record pitch that is not true or false',
        '{"id": "slowed", "speed": 0.85, "pitchFollowsSpeed": 1}',
      ),
    ]) {
      test('$why falls back to the whole built-in list, and is reported', () {
        final result = Tuning.parse(withSound(sound));
        expect(result.tuning.effects.readyMade, const EffectsTuning().readyMade);
        expect(result.problems, contains(startsWith('effects.readyMade')));
      });
    }

    test('a knob is put on its step, and one at its room\'s standard is left out', () {
      final result = Tuning.parse(
        withSound(
          '{"id": "cathedral", "reverb": 55, "room": "hall", '
          '"settings": {"reverbDecay": 6.96, "reverbPreDelay": 45}}',
        ),
      );
      expect(result.problems, isNot(contains(startsWith('effects.readyMade'))));
      expect(result.tuning.effects.readyMade.first.effects.settings, {
        EffectSetting.reverbDecay: 7.0,
      });
    });

    test('one bad ready-made sound falls back to the whole built-in list', () {
      final result = Tuning.parse('''
        {"version": 1, "effects": {"readyMade": [{"id": "lofi", "lofi": 300}]}}''');
      expect(result.tuning.effects.readyMade, const EffectsTuning().readyMade);
      expect(result.problems, contains(startsWith('effects.readyMade')));
    });

    test('a start of 0 would switch nothing on: it falls back', () {
      final result = Tuning.parse('''
        {"version": 1, "effects": {"ranges": {"delay": {"max": 80, "start": 0}}}}''');
      expect(result.tuning.effects.rangeOf(SoundEffect.delay).start, 30);
    });
  });
}

/// The design's starting points (§1j "Ready-made"), as the playback service gets them once picked.
extension on ({SoundEffects effects, double? speed, int? pitch, bool followsSpeed}) {
  /// The pitch it plays: a record's at its speed, or its own.
  double? get playedPitch => followsSpeed ? SpeedPitch.recordPitchOf(speed!) : pitch?.toDouble();
}

const _designed = <String, ({SoundEffects effects, double? speed, int? pitch, bool followsSpeed})>{
  'slowed': (
    effects: SoundEffects(
      isOn: true,
      reverb: 40,
      room: ReverbRoom.hall,
      filter: 20,
      settings: {
        EffectSetting.reverbDecay: 3,
        EffectSetting.reverbHighCut: 3000,
        EffectSetting.filterResonance: 0,
      },
    ),
    speed: 0.85,
    pitch: null,
    followsSpeed: true,
  ),
  'nightcore': (
    effects: SoundEffects(isOn: true, reverb: 15, settings: {EffectSetting.reverbHighCut: 12000}),
    speed: 1.25,
    pitch: null,
    followsSpeed: true,
  ),
  'vaporwave': (
    effects: SoundEffects(
      isOn: true,
      reverb: 40,
      room: ReverbRoom.hall,
      delay: 25,
      chorus: 40,
      lofi: 30,
      settings: {
        EffectSetting.reverbDecay: 5,
        EffectSetting.delayFeedback: 45,
        EffectSetting.delayPingPong: 1,
        EffectSetting.chorusRate: 0.2,
        EffectSetting.lofiWowFlutter: 70,
        EffectSetting.lofiDrive: 0,
      },
    ),
    speed: 0.75,
    pitch: null,
    followsSpeed: true,
  ),
  'lofi': (
    effects: SoundEffects(
      isOn: true,
      lofi: 60,
      settings: {
        EffectSetting.lofiCutoff: 20,
        EffectSetting.lofiWowFlutter: 35,
        EffectSetting.lofiDrive: 0,
        EffectSetting.lofiCrackle: 25,
        EffectSetting.lofiHiss: 10,
        EffectSetting.compressorThreshold: -21,
        EffectSetting.compressorRatio: 2,
        EffectSetting.compressorAttack: 30,
        EffectSetting.compressorRelease: 300,
      },
      compressor: 100,
    ),
    speed: null,
    pitch: null,
    followsSpeed: false,
  ),
  'oldRadio': (
    effects: SoundEffects(
      isOn: true,
      lofi: 70,
      stereoWidth: -100,
      compressor: 100,
      filter: 65,
      settings: {
        EffectSetting.lofiCutoff: 60,
        EffectSetting.lofiWowFlutter: 10,
        EffectSetting.lofiDrive: 8,
        EffectSetting.lofiHiss: 30,
        EffectSetting.compressorThreshold: -27,
        EffectSetting.compressorRatio: 8,
        EffectSetting.compressorAttack: 2,
        EffectSetting.compressorRelease: 100,
        EffectSetting.filterType: 2,
      },
    ),
    speed: null,
    pitch: null,
    followsSpeed: false,
  ),
  'dreamy': (
    effects: SoundEffects(
      isOn: true,
      reverb: 45,
      room: ReverbRoom.hall,
      chorus: 40,
      delay: 30,
      phaser: 30,
      settings: {
        EffectSetting.reverbDecay: 5,
        EffectSetting.chorusDepth: 70,
        EffectSetting.delayFeedback: 50,
        EffectSetting.delayPingPong: 1,
        EffectSetting.phaserRate: 0.1,
        EffectSetting.phaserFeedback: 20,
        EffectSetting.phaserStages: 4,
      },
    ),
    speed: null,
    pitch: null,
    followsSpeed: false,
  ),
  'cathedral': (
    effects: SoundEffects(
      isOn: true,
      reverb: 65,
      room: ReverbRoom.hall,
      settings: {
        EffectSetting.reverbDecay: 7,
        EffectSetting.reverbPreDelay: 35,
        EffectSetting.reverbHighCut: 3000,
        EffectSetting.reverbSize: 100,
      },
    ),
    speed: null,
    pitch: null,
    followsSpeed: false,
  ),
  'singAlong': (
    effects: SoundEffects(isOn: true, lowerVocals: 80, settings: {EffectSetting.vocalsBand: 2}),
    speed: null,
    pitch: null,
    followsSpeed: false,
  ),
};

/// A playback service that never answers: the sheet must not wait for it.
class _NeverAnsweringEffects extends FakeEffectsService {
  @override
  Future<void> save(SoundEffects effects) {
    saved.add(effects);
    return Completer<void>().future;
  }
}

/// Every read waits until its completer in [reads] is completed.
class _SlowEffectsService extends FakeEffectsService {
  final List<Completer<SoundEffects>> reads = [];

  @override
  Future<SoundEffects> read() {
    final answer = Completer<SoundEffects>();
    reads.add(answer);
    return answer.future;
  }
}
