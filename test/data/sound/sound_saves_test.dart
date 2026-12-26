import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/playback/speed_pitch_controller.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/sound/effects_controller.dart';
import 'package:music_player/data/sound/own_sounds.dart';
import 'package:music_player/data/sound/sound_saves.dart';
import 'package:music_player/features/settings/playback/playback_settings.dart';
import 'package:music_player/features/settings/playback/playback_settings_view_model.dart';
import 'package:music_player/features/sound/sound_view_model.dart';
import 'package:music_player/platform/fake_effects_service.dart';
import 'package:music_player/platform/fake_playback_settings_service.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/playback_settings_service.dart';
import 'package:music_player/platform/providers.dart';

import '../settings/full_settings_store.dart';

/// Sound, effects, speed and playback on a full phone: heard, still shown, told once for each run of
/// failures, and written with the newest value once there is room.
void main() {
  late FullSettingsStore store;
  late FakeEffectsService effects;
  late FakeSoundService sound;
  late FakePlaybackSettingsService playback;
  late List<SpeedPitch> played;
  late ProviderContainer c;

  setUp(() {
    store = FullSettingsStore();
    effects = FakeEffectsService();
    sound = FakeSoundService();
    playback = FakePlaybackSettingsService();
    played = [];
    c = ProviderContainer(
      overrides: [
        sharedSettingsStoreProvider.overrideWithValue(store),
        effectsServiceProvider.overrideWithValue(effects),
        soundServiceProvider.overrideWithValue(sound),
        playbackSettingsServiceProvider.overrideWithValue(playback),
        sendSpeedPitchProvider.overrideWithValue((value) async => played.add(value)),
      ],
    );
    addTearDown(() {
      c.dispose();
      effects.dispose();
      sound.dispose();
    });
  });

  int told() => c.read(soundSavesProvider);
  void setFull({required bool isFull}) =>
      store.isFull = effects.isFull = sound.isFull = playback.isFull = isFull;

  EffectsController effectsOf() => c.read(effectsProvider.notifier);

  Future<void> loadEffects() async {
    c.read(effectsProvider);
    await effectsOf().restored;
    await pumpEventQueue();
  }

  test('an equalizer drag', () async {
    c.listen(soundViewModelProvider, (_, _) {});
    await pumpEventQueue();
    final page = c.read(soundViewModelProvider.notifier);
    double shown() => c.read(soundViewModelProvider).selectedOutput!.sound.bassDb;

    setFull(isFull: true);
    for (final db in [1.0, 2.0, 3.0]) {
      page.setBass(db);
    }
    await pumpEventQueue();
    expect(sound.state.activeOutput!.sound.bassDb, 3, reason: 'the newest one plays');
    expect(shown(), 3);
    expect(told(), 1);
    page.setBass(4);
    await pumpEventQueue();
    expect(told(), 1);

    setFull(isFull: false);
    final before = sound.saved.length;
    page.setBass(4);
    await pumpEventQueue();
    expect(sound.saved.skip(before).single.sound.bassDb, 4, reason: 'the same value tries again');
    page.setBass(4);
    await pumpEventQueue();
    expect(sound.saved, hasLength(before + 1), reason: 'saved by now');

    setFull(isFull: true);
    page.setBass(5);
    await pumpEventQueue();
    expect(told(), 2);
  });

  test('one tap on an effect, and a drag', () async {
    await loadEffects();
    setFull(isFull: true);
    effectsOf().setAmount(SoundEffect.reverb, 20);
    await pumpEventQueue();
    // The effects and what the sheet remembers are two files.
    final afterOneTap = told();
    expect(afterOneTap, inInclusiveRange(1, 2));
    for (final amount in [25, 30, 35]) {
      effectsOf().setAmount(SoundEffect.reverb, amount);
      await pumpEventQueue();
    }
    expect(told(), afterOneTap);
    expect(effects.effects.reverb, 35);
    expect(c.read(effectsProvider).effects.reverb, 35);
    expect(effects.onDisk?.reverb, isNot(35));

    setFull(isFull: false);
    effectsOf().setAmount(SoundEffect.reverb, 35);
    await pumpEventQueue();
    expect(effects.onDisk!.reverb, 35);

    setFull(isFull: true);
    effectsOf().setAmount(SoundEffect.reverb, 40);
    await pumpEventQueue();
    expect(told(), greaterThan(afterOneTap));
  });

  test('what the sheet remembers of the effects is written with the next change', () async {
    await loadEffects();
    // With another effect on, these two do not touch the speed, which is in the same file.
    effectsOf().setAmount(SoundEffect.delay, 20);
    await pumpEventQueue();
    store.isFull = true;
    effectsOf().setAmount(SoundEffect.reverb, 20);
    effectsOf().setAmount(SoundEffect.reverb, 0);
    await pumpEventQueue();
    expect(told(), 1);
    expect(store.saved['effects.lastAmounts'], isNot(contains('reverb')));
    store.isFull = false;
    // Another value of the same effect changes nothing in this file by itself.
    effectsOf().setAmount(SoundEffect.reverb, 0);
    await pumpEventQueue();
    expect(store.saved['effects.lastAmounts'], containsPair('reverb', 20));
  });

  test('an own sound that is not saved is told by its own message', () async {
    await loadEffects();
    effectsOf().setAmount(SoundEffect.reverb, 20);
    await pumpEventQueue();
    setFull(isFull: true);
    final undo = c.read(ownSoundActionsProvider).saveNew('Mine');
    await expectLater(effectsOf().stored, throwsException);
    await expectLater(undo(), throwsException);
    await pumpEventQueue();
    expect(told(), 0);
  });

  test('speed and pitch', () async {
    await loadEffects();
    setFull(isFull: true);
    effectsOf()
      ..setOwnSpeed(1.1, save: false)
      ..setOwnSpeed(1.2, save: false)
      ..endDrag();
    await pumpEventQueue();
    effectsOf().setOwnSpeed(1.25);
    await pumpEventQueue();
    expect(played.last.speed, 1.25);
    expect(c.read(speedPitchProvider).speed, 1.25);
    expect(told(), 1);

    setFull(isFull: false);
    effectsOf().setOwnSpeed(1.25);
    await pumpEventQueue();
    expect((await c.read(speedPitchStoreProvider).read())!.speed, 1.25);
    expect(store.saved.values.join(), contains('1.25'));

    setFull(isFull: true);
    effectsOf().setOwnPitch(2);
    await pumpEventQueue();
    expect(told(), 2);
  });

  for (final isDart in [true, false]) {
    test('playback, when ${isDart ? 'the app' : 'the player'} can not write', () async {
      await c.read(playbackSettingsProvider.future);
      await pumpEventQueue();
      void setPartFull({required bool isFull}) =>
          isDart ? store.isFull = isFull : playback.isFull = isFull;
      final page = c.read(playbackSettingsProvider.notifier);
      setPartFull(isFull: true);
      await page.setSongFade(SongFade.short);
      await page.setSongFade(SongFade.long);
      expect(playback.last!['songFade'], SongFade.long.length);
      expect(c.read(playbackSettingsProvider).value!.songFade, SongFade.long);
      expect(told(), 1);

      setPartFull(isFull: false);
      final sent = playback.applied.length;
      await page.setSongFade(SongFade.long);
      expect(store.saved[PlaybackSettings.songFadeKey], 'long');
      expect(playback.applied, hasLength(sent + 1));

      setPartFull(isFull: true);
      await page.setGapless(false);
      expect(told(), 2);
    });
  }

  test('the start on a full phone tells nothing and brings back what was saved', () async {
    store.saved = {PlaybackSettings.songFadeKey: 'long'};
    effects.effects = effects.effects.copyWith(isOn: true, reverb: 30);
    setFull(isFull: true);
    await loadEffects();
    await c.read(playbackSettingsProvider.future);
    c.listen(soundViewModelProvider, (_, _) {});
    await pumpEventQueue();
    expect(c.read(effectsProvider).effects.reverb, 30);
    expect(playback.last!['songFade'], SongFade.long.length);
    expect(told(), 0);
    // The first change by the user is told all the same.
    await c.read(playbackSettingsProvider.notifier).setGapless(false);
    expect(told(), 1);
  });
}
