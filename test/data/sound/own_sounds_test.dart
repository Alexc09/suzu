import 'dart:convert';

import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/playback/speed_pitch_controller.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/effects_store.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/data/settings/speed_pitch_store.dart';
import 'package:music_player/data/sound/effects_controller.dart';
import 'package:music_player/data/sound/own_sounds.dart';
import 'package:music_player/data/sound/own_sounds_codec.dart';
import 'package:music_player/platform/fake_effects_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/shared/effects/effects_wording.dart';

/// "Your sounds" in "EQ & FX": saving, changing, renaming and deleting them with every Undo, and what
/// survives a restart, a half-written file and a narrower tuning.
void main() {
  late InMemorySettingsStore settings;
  late FakeEffectsService service;
  final wording = EffectsWording(lookupAppLocalizations(const Locale('en')));

  setUp(() {
    settings = InMemorySettingsStore();
    service = FakeEffectsService();
  });

  /// A start of the app on the same saved files.
  Future<ProviderContainer> start({Tuning? tuning}) async {
    final c = ProviderContainer(
      overrides: [
        if (tuning != null) tuningProvider.overrideWithValue(tuning),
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
  OwnSoundActions own(ProviderContainer c) => c.read(ownSoundActionsProvider);
  EffectsSummary summary(ProviderContainer c) => c.read(effectsSummaryProvider);
  String line(ProviderContainer c) => wording.names(summary(c));

  /// As one text, so it can stand in a record.
  String names(ProviderContainer c) =>
      c.read(ownSoundsProvider).all.map((sound) => sound.name).join(' | ');
  String idOf(ProviderContainer c, String name) =>
      c.read(ownSoundsProvider).all.firstWhere((sound) => sound.name == name).id;

  /// "Gym": a compressor, a wider sound, and 1.1× with a pitch that stays.
  void setGym(ProviderContainer c) {
    effects(c)
      ..setAmount(SoundEffect.compressor, 60)
      ..setSetting(EffectSetting.compressorRatio, 8)
      ..setAmount(SoundEffect.stereoWidth, 30)
      ..setSoundSpeed(1.1);
  }

  Future<ProviderContainer> startWithGym() async {
    final c = await start();
    setGym(c);
    own(c).saveNew('Gym');
    await pumpEventQueue();
    return c;
  }

  group('a change that is turned back leaves the sound picked again', () {
    /// Each one there and back, by hand.
    final changes = <String, (void Function(EffectsController), void Function(EffectsController))>{
      'an amount': (
        (e) => e.setAmount(SoundEffect.compressor, 40),
        (e) => e.setAmount(SoundEffect.compressor, 60),
      ),
      'a drag of an amount': (
        (e) => e.setAmount(SoundEffect.compressor, 0, amountBefore: 60),
        (e) => e
          ..setAmount(SoundEffect.compressor, 60, amountBefore: 60)
          ..endDrag(),
      ),
      'an effect off and on': (
        (e) => e.toggle(SoundEffect.compressor),
        (e) => e.toggle(SoundEffect.compressor),
      ),
      'one more effect': (
        (e) => e.setAmount(SoundEffect.delay, 30),
        (e) => e.setAmount(SoundEffect.delay, 0),
      ),
      'a knob': (
        (e) => e.setSetting(EffectSetting.compressorRatio, 3),
        (e) => e.setSetting(EffectSetting.compressorRatio, 8),
      ),
      'a drag of a knob': (
        (e) => e.setSetting(EffectSetting.compressorRatio, 3, isDragged: true),
        (e) => e
          ..setSetting(EffectSetting.compressorRatio, 8, isDragged: true)
          ..endDrag(),
      ),
      'a knob the sound leaves alone': (
        (e) => e.setSetting(EffectSetting.compressorAttack, 20),
        (e) => e.setSetting(
          EffectSetting.compressorAttack,
          const EffectsTuning()
              .settingOf(EffectSetting.compressorAttack)
              .standardIn(ReverbRoom.stage),
        ),
      ),
      'the speed': ((e) => e.setSoundSpeed(1.3), (e) => e.setSoundSpeed(1.1)),
      'the speed out of it and in': ((e) => e.toggleSpeed(), (e) => e.toggleSpeed()),
      'a pitch of +0.3': ((e) => e.setSoundPitch(0.3), (e) => e.setSoundPitch(0)),
      'a pitch': ((e) => e.setSoundPitch(2), (e) => e.setSoundPitch(0)),
      'the switch Pitch follows speed': (
        (e) => e.setSoundPitchFollowsSpeed(isOn: true),
        (e) => e
          ..setSoundPitchFollowsSpeed(isOn: false)
          ..setSoundPitch(0),
      ),
    };
    for (final MapEntry(key: name, value: (change, back)) in changes.entries) {
      test('$name, also after a restart', () async {
        final c = await startWithGym();
        final id = idOf(c, 'Gym');
        change(effects(c));
        expect((summary(c).pickedId, summary(c).startedFromId), (null, id));
        back(effects(c));
        expect((summary(c).pickedId, summary(c).startedFromId), (id, null));
        await pumpEventQueue();
        expect(summary(await start()).pickedId, id);
      });
    }

    test('the pitch +0.3 of the sound itself: by a step, and by a drag past it', () async {
      final c = await start();
      effects(c)
        ..setAmount(SoundEffect.reverb, 30)
        ..setSoundPitch(0.3);
      own(c).saveNew('Bright');
      final id = idOf(c, 'Bright');
      effects(c).setSoundPitch(0.4);
      expect(summary(c).startedFromId, id);
      effects(c).setSoundPitch(0.4 - 0.1);
      expect(summary(c).pickedId, id);
      effects(c)
        ..setSoundPitch(-0.2, pitchBefore: 0.3)
        ..setSoundPitch(0, pitchBefore: 0.3)
        // As the slider gives it: 63 of 120 steps.
        ..setSoundPitch(-6 + 63 / 120 * 12, pitchBefore: 0.3)
        ..endDrag();
      expect(summary(c).pickedId, id);
      await pumpEventQueue();
      final again = await start();
      expect(summary(again).pickedId, id);
      expect(summary(again).speedPitch, const SoundSpeedPitch(pitchSemitones: 0.3));
    });

    test('every ready-made sound: a room, an amount and the speed', () async {
      final c = await start();
      for (final sound in const EffectsTuning().readyMade) {
        effects(c).pickSound(sound.id);
        final before = c.read(effectsProvider).effects;
        final speed = effects(c).content.speedPitch.speed;
        effects(c)
          ..setAmount(SoundEffect.chorus, before.chorus == 50 ? 60 : 50)
          ..setSoundSpeed(speed == 1.5 ? 1.4 : 1.5);
        expect(summary(c).startedFromId, sound.id);
        effects(c)
          ..setAmount(SoundEffect.chorus, before.chorus)
          ..setSoundSpeed(speed ?? 1);
        expect(summary(c).pickedId, sound.id, reason: sound.id);
      }
    });

    test('a drag that only comes past the sound’s value does not pick it', () async {
      final c = await startWithGym();
      effects(c)
        ..setAmount(SoundEffect.compressor, 50, amountBefore: 60)
        ..setAmount(SoundEffect.compressor, 60, amountBefore: 60);
      expect(summary(c).pickedId, isNull);
      effects(c)
        ..setAmount(SoundEffect.compressor, 70, amountBefore: 60)
        ..endDrag();
      expect(summary(c).startedFromId, idOf(c, 'Gym'));
    });

    test('a file of an older version that has it as changed', () async {
      final c = await startWithGym();
      final id = idOf(c, 'Gym');
      final older = {...settings.saved, EffectsStore.startedFromKey: id};
      older[EffectsStore.pickedKey] = null;
      settings = InMemorySettingsStore(older);
      expect(summary(await start()).pickedId, id);
    });
  });

  test('the mark on a tile: its knobs are no longer those of the sound', () async {
    final c = await startWithGym();
    bool isMarked() => c.read(areEffectSettingsChangedProvider(SoundEffect.compressor));
    c.listen(areEffectSettingsChangedProvider(SoundEffect.compressor), (_, _) {});
    expect(isMarked(), isFalse);
    effects(c).setSetting(EffectSetting.compressorRatio, 3);
    expect(isMarked(), isTrue);
    effects(c).resetSettings(SoundEffect.compressor);
    expect(isMarked(), isTrue, reason: 'the standard is not what Gym has');
    effects(c).setSetting(EffectSetting.compressorRatio, 8);
    expect(isMarked(), isFalse);
    effects(c).clear();
    effects(c)
      ..setAmount(SoundEffect.compressor, 60)
      ..setSetting(EffectSetting.compressorRatio, 8);
    expect(isMarked(), isTrue, reason: 'set by hand: against the standard');
  });

  group('changed', () {
    test('names the sound it started from until it is picked, cleared or all off', () async {
      final c = await start();
      effects(c).pickSound('nightcore');
      expect((line(c), summary(c).saveMode), ('Nightcore', SaveMode.copy));
      effects(c).setSoundSpeed(1.3);
      expect((line(c), summary(c).saveMode), ('Nightcore, changed', SaveMode.saveNew));
      effects(c).setSetting(EffectSetting.reverbDecay, 4);
      expect(line(c), 'Nightcore, changed', reason: 'a second change keeps it');
      effects(c)
        ..toggle(SoundEffect.reverb)
        ..toggleSpeed();
      expect((c.read(effectsProvider).sourceId, summary(c).isAnySet), (null, false));
      effects(c).toggle(SoundEffect.delay);
      expect((line(c), summary(c).saveMode), ('Delay', SaveMode.saveNew));
      effects(c)
        ..pickSound('lofi')
        ..setAmount(SoundEffect.lofi, 20)
        ..clear();
      expect(c.read(effectsProvider).sourceId, isNull);
    });

    test('a knob, the room and Pitch follows speed count as changes; an effect that is off does '
        'not', () async {
      final c = await start();
      for (final change in <void Function()>[
        () => effects(c).setSetting(EffectSetting.reverbSize, 10),
        () => effects(c).setRoom(ReverbRoom.smallRoom),
        () => effects(c).setSoundPitchFollowsSpeed(isOn: false),
      ]) {
        effects(c).pickSound('cathedral');
        effects(c).pickSound('slowed');
        change();
        expect(line(c), 'Slowed + reverb, changed');
      }
      effects(c).pickSound('slowed');
      effects(c).setSetting(EffectSetting.delayFeedback, 80);
      expect(line(c), 'Slowed + reverb');
    });

    test('a drag through 0 keeps the sound it started from, and 0 at its end forgets it', () async {
      final c = await start();
      effects(c)
        ..pickSound('singAlong')
        ..setAmount(SoundEffect.lowerVocals, 0, amountBefore: 80)
        ..setAmount(SoundEffect.lowerVocals, 40, amountBefore: 80)
        ..endDrag();
      expect(line(c), 'Sing along, changed');
      effects(c)
        ..setAmount(SoundEffect.lowerVocals, 0, amountBefore: 40)
        ..endDrag();
      expect(c.read(effectsProvider).sourceId, isNull);
    });

    test('is still there after a restart, and switched off', () async {
      final c = await start();
      effects(c)
        ..pickSound('nightcore')
        ..setAmount(SoundEffect.reverb, 50)
        ..setOn(isOn: false);
      await pumpEventQueue();
      final again = await start();
      expect(line(again), 'Nightcore, changed');
      expect(
        (summary(again).isOff, wording.line(summary(again))),
        (true, 'Off. You hear the original.'),
      );
    });

    test('a long name with “, changed” is never counted as effects', () async {
      final c = await start();
      setGym(c);
      own(c).saveNew('A very long name of 30 letters');
      effects(c).setAmount(SoundEffect.reverb, 20);
      expect(wording.line(summary(c)), 'A very long name of 30 letters, changed');
    });
  });

  group('picking over changes that are not saved', () {
    test('gives them back, with the sound they came from', () async {
      final c = await start();
      effects(c).setOwnSpeed(0.9);
      effects(c).pickSound('slowed');
      expect(effects(c).pickSound('lofi'), isNull, reason: 'nothing was lost');
      effects(c).pickSound('slowed');
      effects(c).setAmount(SoundEffect.delay, 30);
      effects(c).setSoundSpeed(0.7);
      final before = effects(c).content;
      final lost = effects(c).pickSound('slowed');
      expect((line(c), lost?.state.startedFromId), ('Slowed + reverb', 'slowed'));
      effects(c).putBack(lost!);
      expect((effects(c).content, line(c)), (before, 'Slowed + reverb, changed'));
      effects(c).clear();
      expect(c.read(speedPitchProvider).speed, 0.9, reason: 'still the own speed');
    });

    test('whose sound is deleted before the Undo: the effects come back, without a name', () async {
      final c = await startWithGym();
      effects(c).toggle(SoundEffect.delay);
      final lost = effects(c).pickSound('lofi')!;
      own(c).delete(idOf(c, 'Gym'));
      effects(c).putBack(lost);
      expect(c.read(effectsProvider).sourceId, isNull);
      expect(line(c), 'Speed 1.1×, Delay, Compressor, Stereo width');
    });

    test('set by hand: no sound to name', () async {
      final c = await start();
      effects(c).toggle(SoundEffect.delay);
      final lost = effects(c).pickSound('dreamy')!;
      expect(lost.state.sourceId, isNull);
      effects(c).putBack(lost);
      expect((line(c), service.effects.delay, service.effects.chorus), ('Delay', 30, 0));
    });
  });

  group('saving', () {
    test('keeps effects, knobs, room, speed and pitch; picking it brings them all back', () async {
      final c = await start();
      effects(c)
        ..setAmount(SoundEffect.reverb, 40)
        ..setRoom(ReverbRoom.smallRoom)
        ..setSetting(EffectSetting.reverbDecay, 3)
        ..setSetting(EffectSetting.phaserRate, 1) // Phaser is off.
        ..setSoundSpeed(0.85)
        ..setSoundPitch(2);
      final what = effects(c).content;
      expect(what.effects.settings, {EffectSetting.reverbDecay: 3.0});
      own(c).saveNew('Late drive');
      expect((line(c), summary(c).saveMode), ('Late drive', SaveMode.nothingNew));
      await pumpEventQueue();
      final again = await start();
      expect(line(again), 'Late drive');
      effects(again).pickSound('lofi');
      effects(again).pickSound(idOf(again, 'Late drive'));
      expect(effects(again).content, what);
      expect((service.effects.isOn, service.effects.room), (true, ReverbRoom.smallRoom));
      expect(c.read(speedPitchProvider).pitchHeard, 2);
    });

    test('Pitch follows speed goes with it', () async {
      final c = await start();
      effects(c).pickSound('nightcore');
      own(c).saveNew('My Nightcore');
      await pumpEventQueue();
      final again = await start();
      effects(again)
        ..clear()
        ..pickSound(idOf(again, 'My Nightcore'));
      final heard = again.read(speedPitchProvider);
      expect((heard.speed, heard.pitchHeard), (1.25, SpeedPitch.recordPitchOf(1.25)));
    });

    test('while switched off saves the sound, and stays off', () async {
      final c = await start();
      setGym(c);
      effects(c).setOn(isOn: false);
      own(c).saveNew('Gym');
      expect((summary(c).isOff, summary(c).pickedId), (true, idOf(c, 'Gym')));
      expect(c.read(ownSoundsProvider).all.single.content.speedPitch.speed, 1.1);
    });

    test('Undo takes a new sound away and brings back the changes', () async {
      final c = await start();
      effects(c)
        ..pickSound('slowed')
        ..setAmount(SoundEffect.delay, 25);
      final undo = own(c).saveNew('My Slowed + reverb');
      expect(line(c), 'My Slowed + reverb');
      undo();
      expect((names(c), line(c)), ('', 'Slowed + reverb, changed'));
      await pumpEventQueue();
      final again = await start();
      expect((names(again), line(again)), ('', 'Slowed + reverb, changed'));
    });

    test('Undo leaves alone what was set after saving', () async {
      final c = await startWithGym();
      final gym = idOf(c, 'Gym');
      final had = effects(c).content;
      effects(c).toggle(SoundEffect.delay);
      final undoInto = own(c).saveInto(gym);
      effects(c).setAmount(SoundEffect.reverb, 40);
      final heard = effects(c).content;
      undoInto();
      expect(effects(c).content, heard);
      expect(c.read(ownSoundsProvider).byId(gym)!.content, had);

      final undoNew = own(c).saveNew('Late drive');
      effects(c).setAmount(SoundEffect.reverb, 60);
      undoNew();
      expect((names(c), c.read(effectsProvider).effects.reverb), ('Gym', 60));
    });

    test('into an own sound, and Undo gives back what it had', () async {
      final c = await startWithGym();
      final gym = idOf(c, 'Gym');
      final had = effects(c).content;
      effects(c)
        ..toggle(SoundEffect.delay)
        ..setSoundSpeed(1.3);
      expect((line(c), summary(c).saveMode), ('Gym, changed', SaveMode.saveChanges));
      final changed = effects(c).content;
      final undo = own(c).saveInto(gym);
      expect((line(c), c.read(ownSoundsProvider).byId(gym)!.content), ('Gym', changed));
      undo();
      expect(c.read(ownSoundsProvider).byId(gym)!.content, had);
      expect((effects(c).content, line(c)), (changed, 'Gym, changed'));
      effects(c).pickSound(gym);
      expect(effects(c).content, had);
    });

    test('the last used comes first, also after a restart', () async {
      final c = await startWithGym();
      own(c).saveNew('Second');
      own(c).saveNew('Third');
      expect(names(c), 'Third | Second | Gym');
      effects(c).pickSound(idOf(c, 'Gym'));
      await pumpEventQueue();
      expect(names(await start()), 'Gym | Third | Second');
    });

    test('a ready-made sound is never written', () async {
      final c = await start();
      final before = [...c.read(tuningProvider).effects.readyMade];
      effects(c).pickSound('cathedral');
      own(c).saveNew('My Cathedral');
      effects(c).setAmount(SoundEffect.reverb, 10);
      own(c).saveInto(idOf(c, 'My Cathedral'));
      expect(c.read(tuningProvider).effects.readyMade, before);
      effects(c).pickSound('cathedral');
      expect(service.effects.reverb, 65);
    });
  });

  group('rename and delete', () {
    test('renaming the picked or the changed sound keeps it, with Undo', () async {
      final c = await startWithGym();
      final undo = own(c).rename(idOf(c, 'Gym'), 'Gym at home');
      expect(line(c), 'Gym at home');
      effects(c).toggle(SoundEffect.delay);
      expect(line(c), 'Gym at home, changed');
      undo();
      expect((names(c), line(c)), ('Gym', 'Gym, changed'));
      await pumpEventQueue();
      expect(line(await start()), 'Gym, changed');
    });

    test('deleting the picked sound leaves it playing, not saved; Undo picks it again', () async {
      final c = await startWithGym();
      own(c).saveNew('Second');
      effects(c).pickSound(idOf(c, 'Gym'));
      final playing = service.effects;
      final undo = own(c).delete(idOf(c, 'Gym'));
      expect((names(c), service.effects), ('Second', playing));
      expect(
        (line(c), summary(c).saveMode),
        ('Speed 1.1×, Compressor, Stereo width', SaveMode.saveNew),
      );
      undo();
      expect((names(c), line(c)), ('Gym | Second', 'Gym'));
    });

    test('deleting the sound it started from; Undo says changed again', () async {
      final c = await startWithGym();
      effects(c).toggle(SoundEffect.delay);
      final undo = own(c).delete(idOf(c, 'Gym'));
      expect(line(c), isNot(contains('changed')));
      await pumpEventQueue();
      expect(line(await start()), line(c), reason: 'no id of a sound that is gone');
      undo();
      expect(line(c), 'Gym, changed');
    });

    test('Undo of Delete never claims what was changed or picked since', () async {
      final c = await startWithGym();
      final gym = idOf(c, 'Gym');
      var undo = own(c).delete(gym);
      effects(c).toggle(SoundEffect.delay);
      undo();
      expect(line(c), 'Gym, changed');
      undo = own(c).delete(gym);
      effects(c).pickSound('lofi');
      undo();
      expect(line(c), 'Lo-fi');
      effects(c).pickSound(gym);
      undo = own(c).delete(gym);
      effects(c).clear();
      undo();
      expect((names(c), c.read(effectsProvider).sourceId), ('Gym', null));
    });

    test('Undo of Delete gives no name to what was set from nothing since', () async {
      final switchOff = <String, void Function(ProviderContainer c)>{
        'tile by tile': (c) {
          for (final effect in summary(c).effects) {
            effects(c).toggle(effect);
          }
          effects(c).toggleSpeed();
        },
        'Clear': (c) => effects(c).clear(),
        'another sound, then Clear': (c) => effects(c)
          ..pickSound('lofi')
          ..clear(),
      };
      for (final MapEntry(key: way, value: switchAllOff) in switchOff.entries) {
        settings = InMemorySettingsStore();
        service = FakeEffectsService();
        final c = await startWithGym();
        final undo = own(c).delete(idOf(c, 'Gym'));
        switchAllOff(c);
        expect(summary(c).isAnySet, isFalse, reason: way);
        effects(c).toggle(SoundEffect.delay);
        undo();
        expect((names(c), line(c)), ('Gym', 'Delay'), reason: way);
      }
    });

    test('one that is not in use goes back to its place', () async {
      final c = await startWithGym();
      own(c).saveNew('Second');
      own(c).saveNew('Third');
      own(c).delete(idOf(c, 'Second'))();
      expect((names(c), line(c)), ('Third | Second | Gym', 'Third'));
    });
  });

  group('the saved file', () {
    Map<String, Object?> saved(String id, {Map<String, Object?> more = const {}}) => {
      'version': 1,
      'id': id,
      'name': id,
      'effects': {'reverb': 40},
      ...more,
    };

    test('a broken, newer or foreign entry is left out, the others stay, and it is not '
        'lost', () async {
      final bad = <Object?>[
        'text',
        saved('own-newer', more: {'version': 2}),
        saved(
          'own-effect',
          more: {
            'effects': {'shimmer': 10},
          },
        ),
        saved(
          'own-knob',
          more: {
            'settings': {'reverbSparkle': 1},
          },
        ),
        saved(
          'own-amount',
          more: {
            'effects': {'reverb': 400},
          },
        ),
        saved('own-speed', more: {'speed': 0}),
        saved('own-follow', more: {'pitchFollowsSpeed': true}),
        saved('own-noname', more: {'name': '  '}),
        saved('nightcore'),
        saved('own-1', more: {'name': 'the same id again'}),
      ];
      settings = InMemorySettingsStore({
        EffectsStore.ownSoundsKey: [saved('own-1'), ...bad, saved('own-2')],
      });
      final c = await start();
      expect(names(c), 'own-1 | own-2');
      effects(c).pickSound('nightcore');
      expect(service.effects.reverb, 15, reason: 'the ready-made one');
      effects(c).pickSound('own-2');
      await pumpEventQueue();
      final written = (await settings.read())[EffectsStore.ownSoundsKey]! as List;
      expect(written.length, 2 + bad.length);
      expect(written.skip(2), bad);
    });

    test('no list at all is no sound', () async {
      settings = InMemorySettingsStore({EffectsStore.ownSoundsKey: 'x'});
      expect(names(await start()), '');
    });

    test('goes through JSON and back unchanged', () async {
      final c = await startWithGym();
      effects(c).pickSound('vaporwave');
      own(c).saveNew('My Vaporwave');
      final sounds = c.read(ownSoundsProvider);
      expect(ownSoundsFromJson(jsonDecode(jsonEncode(ownSoundsToJson(sounds)))), sounds);
    });

    test('the new sound and its pick are one write', () async {
      final c = await start();
      setGym(c);
      await pumpEventQueue();
      final store = _WriteLog(await settings.read());
      settings = store;
      final again = await start();
      store.writes.clear();
      own(again).saveNew('Gym');
      await pumpEventQueue();
      for (final write in store.writes) {
        final sounds = ownSoundsFromJson(write[EffectsStore.ownSoundsKey])!;
        expect(write[EffectsStore.pickedKey], sounds.all.single.id);
      }
      expect(store.writes, isNotEmpty);
    });

    test('closed between a pick and its speed: the sound counts as changed', () async {
      final c = await startWithGym();
      await pumpEventQueue();
      expect(names(c), 'Gym');
      // The effects were saved by the playback service, the speed was not.
      service.effects = service.effects.copyWith(compressor: 20);
      expect(line(await start()), 'Gym, changed');
    });

    test('an id that is gone is forgotten', () async {
      service.effects = const SoundEffects(isOn: true, delay: 30);
      settings = InMemorySettingsStore({EffectsStore.pickedKey: 'own-gone'});
      expect(line(await start()), 'Delay');
      settings = InMemorySettingsStore({EffectsStore.startedFromKey: 'own-gone'});
      expect(line(await start()), 'Delay');
    });

    test('a narrower tuning plays the sound inside its ranges, still picked, and keeps what was '
        'saved', () async {
      final c = await start();
      effects(c)
        ..setAmount(SoundEffect.delay, 90)
        ..setSetting(EffectSetting.delayFeedback, 80)
        ..setSoundSpeed(1.9)
        ..setSoundPitch(6);
      own(c).saveNew('Loud');
      await pumpEventQueue();
      const normal = EffectsTuning();
      final narrow = Tuning(
        effects: EffectsTuning(
          ranges: {...normal.ranges, SoundEffect.delay: (min: 0, max: 50, start: 30)},
          settings: {
            ...EffectsTuning.defaultSettings,
            EffectSetting.delayFeedback: const SettingTuning(
              min: 5,
              max: 40,
              step: 1,
              standard: 35,
            ),
          },
        ),
        speedPitch: const SpeedPitchTuning(maxSpeed: 1.2, maxPitchSemitones: 4),
      );
      final again = await start(tuning: narrow);
      expect(line(again), 'Loud');
      effects(again)
        ..clear()
        ..pickSound(idOf(again, 'Loud'));
      expect(
        (service.effects.delay, service.effects.settings[EffectSetting.delayFeedback]),
        (50, 40),
      );
      final heard = again.read(speedPitchProvider);
      expect((heard.speed, heard.pitchHeard), (1.2, 4));
      await pumpEventQueue();
      final wide = await start();
      effects(wide)
        ..clear()
        ..pickSound(idOf(wide, 'Loud'));
      expect(service.effects.delay, 90, reason: 'nothing was cut in the file');
    });

    test('no ready-made id looks like an own one', () {
      expect(EffectsTuning.readyMadeIds.where(OwnSound.isOwnId), isEmpty);
    });
  });

  test('values as version 1.2 saved them: a speed loan without a switch loan, and no last '
      'values', () async {
    service.effects = const SoundEffects(isOn: true, delay: 30);
    settings = InMemorySettingsStore({
      SpeedPitchStore.speedKey: 0.85,
      SpeedPitchStore.pitchSemitonesKey: 0,
      SpeedPitchStore.ownSpeedKey: 1.25,
      SpeedPitchStore.lentSpeedKey: 0.85,
    });
    final c = await start();
    final heard = c.read(speedPitchProvider);
    expect((heard.speed, summary(c).speedPitch), (0.85, const SoundSpeedPitch(speed: 0.85)));
    expect(line(c), 'Speed 0.85×, Delay');
    expect((effects(c).lastSpeed, effects(c).lastPitch), (0.85, 2));
    effects(c).setOn(isOn: false);
    expect(c.read(speedPitchProvider).speed, 1.25);
    effects(c).clear();
    expect(c.read(speedPitchProvider), const SpeedPitch(speed: 1.25, pitchSemitones: 0));
  });
}

class _WriteLog extends InMemorySettingsStore {
  _WriteLog(super.initial);

  final List<Map<String, Object?>> writes = [];

  @override
  Future<void> write(Map<String, Object?> values) {
    writes.add(values);
    return super.write(values);
  }
}
