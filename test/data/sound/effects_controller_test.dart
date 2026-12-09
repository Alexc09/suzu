import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/playback/speed_pitch_controller.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/data/settings/speed_pitch_store.dart';
import 'package:music_player/data/sound/effects_controller.dart';
import 'package:music_player/platform/fake_effects_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';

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
  Future<ProviderContainer> start() async {
    final c = ProviderContainer(
      overrides: [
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
  const slowed = SpeedPitch(speed: 0.85, pitchSemitones: -3);

  Future<ProviderContainer> startWithOwnSpeed() async {
    final c = await start();
    await c.read(speedPitchProvider.notifier).setSpeed(own.speed);
    await c.read(speedPitchProvider.notifier).setPitch(own.pitchSemitones);
    return c;
  }

  bool plays(ProviderContainer c, SpeedPitch value) =>
      speed(c).speed == value.speed && speed(c).pitchSemitones == value.pitchSemitones;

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

  group('Slowed + reverb gives the user\'s own speed and pitch back', () {
    test('picked, it plays slowed; switched off, the own ones; on again, slowed', () async {
      final c = await startWithOwnSpeed();
      effects(c).pickReadyMade('slowed');
      await pumpEventQueue();
      expect(plays(c, slowed), isTrue);
      expect(service.effects, const SoundEffects(isOn: true, reverb: 35, room: ReverbRoom.hall));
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
      effects(c).pickReadyMade('slowed');
      await pumpEventQueue();
      final cleared = effects(c).clear();
      await pumpEventQueue();
      expect(plays(c, own), isTrue);
      expect(c.read(effectsSummaryProvider).isAnySet, isFalse);

      effects(c).undoClear(cleared);
      await pumpEventQueue();
      expect(plays(c, slowed), isTrue);
      expect(c.read(effectsSummaryProvider).pickedId, 'slowed');
    });

    test('another sound, or a second tap on the chip, gives them back', () async {
      final c = await startWithOwnSpeed();
      effects(c).pickReadyMade('slowed');
      await pumpEventQueue();
      effects(c).pickReadyMade('lofi');
      await pumpEventQueue();
      expect(plays(c, own), isTrue);
      expect(service.effects, const SoundEffects(isOn: true, lofi: 60));

      effects(c).pickReadyMade('slowed');
      await pumpEventQueue();
      effects(c).pickReadyMade('slowed');
      await pumpEventQueue();
      expect(plays(c, own), isTrue);
      expect(service.effects.reverb, 0);
    });

    test('a speed set by hand meanwhile stays, and un-picks the chip', () async {
      final c = await startWithOwnSpeed();
      effects(c).pickReadyMade('slowed');
      await pumpEventQueue();
      await c.read(speedPitchProvider.notifier).setSpeed(1.5);
      expect(c.read(effectsSummaryProvider).pickedId, isNull);
      expect(c.read(effectsSummaryProvider).hasPitch, isTrue);

      effects(c).setOn(isOn: false);
      await pumpEventQueue();
      expect(speed(c).speed, 1.5, reason: 'the user\'s new speed is theirs');
      expect(speed(c).pitchSemitones, own.pitchSemitones);
      effects(c).clear();
      await pumpEventQueue();
      expect(speed(c).speed, 1.5);
    });

    test('also when the app was closed in between, while on and while off', () async {
      var c = await startWithOwnSpeed();
      effects(c).pickReadyMade('slowed');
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
      effects(c).pickReadyMade('slowed');
      await pumpEventQueue();
      c.dispose();
      // The playback service saved "off", the app had no time to give the speed back.
      service.effects = service.effects.copyWith(isOn: false);
      c = await start();
      expect(plays(c, own), isTrue);
    });
  });

  test(
    'after a restore it reads the effects again, and drops a pick they no longer match',
    () async {
      final c = await start();
      effects(c).pickReadyMade('singAlong');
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
      effects(c).pickReadyMade('slowed');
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
      print('SENT $sent');
      expect(sent.last.speed, 1.0, reason: 'the player plays what the screen shows');
    },
  );

  test('a changed room un-picks only while Reverb is on', () async {
    final c = await start();
    effects(c).pickReadyMade('singAlong');
    effects(c).setRoom(ReverbRoom.smallRoom);
    expect(c.read(effectsSummaryProvider).pickedId, 'singAlong');
    effects(c).pickReadyMade('concertHall');
    effects(c).setRoom(ReverbRoom.stage);
    expect(c.read(effectsSummaryProvider).pickedId, isNull);
  });

  group('tuning', () {
    test('the file\'s ready-made sounds are the design\'s', () {
      final sounds = const Tuning().effects.readyMade;
      expect([for (final s in sounds) s.id], EffectsTuning.readyMadeIds);
      expect(sounds.first.speed, 0.85);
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

/// A playback service that never answers: the sheet must not wait for it.
class _NeverAnsweringEffects extends FakeEffectsService {
  @override
  Future<void> save(SoundEffects effects) {
    saved.add(effects);
    return Completer<void>().future;
  }
}
