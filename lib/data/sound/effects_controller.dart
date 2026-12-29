import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint, mapEquals;
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../platform/models.dart';
import '../../platform/providers.dart';
import '../config/tuning.dart';
import '../playback/speed_pitch_controller.dart';
import '../providers.dart';
import '../settings/effects_store.dart';
import '../settings/settings_providers.dart';
import 'effects_state.dart';
import 'own_sound.dart';
import 'sound_effect.dart';
import 'sound_saves.dart';

export 'effects_state.dart';
export 'own_sound.dart';
export 'sound_effect.dart';

final effectsStoreProvider = Provider<EffectsStore>(
  (ref) => EffectsStore(ref.watch(keyValueSettingsProvider)),
);

extension on ReadyMadeSound {
  SoundContent get content => SoundContent(
    effects: effects,
    speedPitch: SoundSpeedPitch(
      speed: speed,
      pitchSemitones: pitchSemitones?.toDouble(),
      pitchFollowsSpeed: pitchFollowsSpeed,
    ),
  );
}

/// "Your sounds". [EffectsController] reads and saves them with the effects, and `OwnSoundActions`
/// changes them.
class OwnSoundsHolder extends Notifier<OwnSounds> {
  @override
  OwnSounds build() => const OwnSounds();

  void _hold(OwnSounds sounds) => state = sounds;
}

final ownSoundsProvider = NotifierProvider<OwnSoundsHolder, OwnSounds>(OwnSoundsHolder.new);

/// What is set at one moment, for Undo.
typedef EffectsSnapshot = ({EffectsState state, SpeedPitch speedPitch});

/// The sound effects for every song and output (the sheet "EQ & FX", the player's badge).
class EffectsController extends Notifier<EffectsState> {
  /// Until the saved effects are read, for a moment at the start, a tap would replace them.
  bool _isLoaded = false;

  /// The deleted sound that what is set came from, for [recognise]. Null once another sound is in use
  /// or nothing is left of it: what is set after that did not come from it.
  String? _deletedSourceId;

  /// Only the last of several reads counts.
  int _readCount = 0;
  late Future<void> _restored;

  /// The saved effects, speed and pitch have been read, also when a restored backup made that start
  /// again.
  Future<void> get restored => _restored;

  /// Done when the last change of the effects has reached the player.
  Future<void> get sent => _sent;

  /// The last change of what is saved is on the disk. Fails when it could not be written.
  Future<void> get stored => _stored;
  Future<void> _stored = Future.value();

  Future<void> _sent = Future.value();

  late SoundSaves _saves;
  bool _isWaitingForSave = false;
  bool _isChangedWhileWaiting = false;
  int _storesRunning = 0;

  @override
  EffectsState build() {
    _saves = ref.read(soundSavesProvider.notifier);
    unawaited(reloadSaved());
    return EffectsState(effects: SoundEffects(room: _tuning.startRoom));
  }

  EffectsTuning get _tuning => ref.read(tuningProvider).effects;
  SpeedPitchController get _speedPitch => ref.read(speedPitchProvider.notifier);

  /// Also after a restored backup, which replaces the effects.
  Future<void> reloadSaved() => _restored = _readSaved();

  Future<void> _readSaved() async {
    final read = ++_readCount;
    _isLoaded = false;
    var effects = SoundEffects(room: _tuning.startRoom);
    try {
      effects = await ref.read(effectsServiceProvider).read();
    } on PlatformException catch (error) {
      debugPrint('The sound effects could not be read: $error');
    }
    if (!ref.mounted) return;
    final store = ref.read(effectsStoreProvider);
    final remembered = await store.read();
    final ownSounds = await store.readOwnSounds();
    if (!ref.mounted) return;
    final speedPitch = _speedPitch;
    await speedPitch.restored;
    if (!ref.mounted) return;
    if (read != _readCount) return _restored;
    ref.read(ownSoundsProvider.notifier)._hold(ownSounds);
    _deletedSourceId = null;
    state = _withKnownSource(remembered.copyWith(effects: effects));
    _isLoaded = true;
    // The app can have been closed between the two.
    try {
      await speedPitch.playLoans(isPlaying: effects.isOn, tells: false);
    } on Exception catch (error) {
      // What was saved has been read all the same.
      debugPrint('The speed and pitch could not be set: $error');
    }
    if (ref.mounted) _settle(tells: false);
  }

  OwnSounds get _ownSounds => ref.read(ownSoundsProvider);

  /// What the sound [id] sets, with every value inside today's ranges; null when there is no such
  /// sound (any more).
  SoundContent? _contentOf(String? id) {
    final content = _tuning.readyMadeOf(id)?.content ?? _ownSounds.byId(id)?.content;
    return content == null ? null : _fitted(content);
  }

  SoundContent _fitted(SoundContent content) => SoundContent(
    effects: _onlyHeard(_tuning.fitted(content.effects)),
    speedPitch: _speedPitch.snappedSound(content.speedPitch),
  );

  /// [state] with its sound picked while it plays just like that, also after a change was turned back,
  /// and forgotten when it is gone. What plays and what is picked are saved apart, so the app can have
  /// been closed between the two.
  EffectsState _withKnownSource(EffectsState state) {
    final id = state.sourceId;
    final saved = _contentOf(id);
    if (saved == null) return state.withSource();
    final isAsSaved = _isSame(saved, _contentIn(state.effects));
    return isAsSaved ? state.withSource(pickedId: id) : state.withSource(startedFromId: id);
  }

  bool _isSame(SoundContent a, SoundContent b) => _fitted(a) == _fitted(b);

  /// What is set, as a sound of its own.
  SoundContent get content => _contentIn(state.effects);

  SoundContent _contentIn(SoundEffects effects) =>
      SoundContent(effects: _onlyHeard(effects), speedPitch: _soundSpeedPitch);

  /// Without what makes no difference: the knobs of effects that are off, the room without Reverb, and
  /// the switch.
  SoundEffects _onlyHeard(SoundEffects effects) => effects.copyWith(
    isOn: false,
    room: effects.reverb == 0 ? _tuning.startRoom : null,
    settings: Map.unmodifiable({
      for (final MapEntry(:key, :value) in effects.settings.entries)
        if (key.effect.amountIn(effects) != 0) key: value,
    }),
  );

  /// What a tap on the tile switches on.
  int lastAmountOf(SoundEffect effect) {
    final amount = state.amountOf(effect);
    return amount != 0 ? amount : state.lastAmounts[effect] ?? _tuning.rangeOf(effect).start;
  }

  /// On with its last amount, or off.
  void toggle(SoundEffect effect) =>
      setAmount(effect, state.amountOf(effect) == 0 ? lastAmountOf(effect) : 0);

  /// Sets the nearest step to [amount]; 0 is off, and a later tap then goes back to [amountBefore]:
  /// a drag down to 0 must not leave the 5 it came past.
  void setAmount(SoundEffect effect, num amount, {int? amountBefore}) {
    final current = state.amountOf(effect);
    final next = _tuning.snapped(effect, amount);
    if (!_isLoaded) return;
    if (next == current) return _saveAgain();
    // Switching one on means wanting to hear it.
    final isSwitchedOn = current == 0;
    final wasOn = state.effects.isOn;
    _change(
      state.unpicked.copyWith(
        effects: effect.withAmount(state.effects, next).copyWith(isOn: wasOn || isSwitchedOn),
        lastAmounts: next != 0
            ? state.lastAmounts
            : {...state.lastAmounts, effect: amountBefore ?? current},
      ),
    );
    if (isSwitchedOn && !wasOn) unawaited(_speedPitch.playLoans(isPlaying: true));
    if (amountBefore == null) _settle();
  }

  /// The finger let go of a tile. During the drag nothing settles or saves a speed: it may only be on
  /// its way through 0, 1× or 0 st.
  void endDrag() {
    unawaited(_speedPitch.change(ref.read(speedPitchProvider)));
    _settle();
  }

  /// The reverb's own settings start again from the new room's.
  void setRoom(ReverbRoom room) {
    if (!_isLoaded) return;
    if (room == state.effects.room) return _saveAgain();
    _change(
      _unpickedIf(state.effects.reverb != 0).copyWith(
        effects: state.effects.copyWith(room: room, settings: _without(SoundEffect.reverb)),
      ),
    );
    _settle();
  }

  /// Whether [effect]'s settings are no longer those of the sound in use, or while that does not set
  /// them, the standard: the tile shows a mark.
  bool areSettingsChanged(SoundEffect effect) {
    final source = _contentOf(state.sourceId)?.effects;
    final isSetBySource =
        source != null &&
        effect.amountIn(source) != 0 &&
        (effect != SoundEffect.reverb || source.room == state.effects.room);
    return !mapEquals(
      _shownSettingsOf(effect, state.effects),
      isSetBySource ? _shownSettingsOf(effect, source) : const {},
    );
  }

  static Map<EffectSetting, double> _shownSettingsOf(SoundEffect effect, SoundEffects effects) => {
    for (final MapEntry(key: setting, :value) in effects.settings.entries)
      if (setting.effect == effect && !setting.isHidden) setting: value,
  };

  /// The value [setting] plays with: its own, or the standard (the reverb's is its room's).
  double settingOf(EffectSetting setting) =>
      state.effects.settings[setting] ?? _tuning.settingOf(setting).standardIn(state.effects.room);

  /// Sets one of an effect's own settings to the nearest step, also while the effect is off (it waits
  /// for it). The standard value is kept as no setting at all. A drag ends with [endDrag].
  void setSetting(EffectSetting setting, num value, {bool isDragged = false}) {
    if (!_isLoaded) return;
    final tuning = _tuning.settingOf(setting);
    final next = tuning.snapped(value);
    final settings = {...state.effects.settings}..remove(setting);
    if (next != tuning.standardIn(state.effects.room)) settings[setting] = next;
    _changeSettings(setting.effect, settings, isDragged: isDragged);
  }

  /// "Standard sound": [effect]'s settings back to the standard; its amount stays.
  void resetSettings(SoundEffect effect) {
    if (!_isLoaded) return;
    _changeSettings(effect, _without(effect));
  }

  Map<EffectSetting, double> _without(SoundEffect effect) =>
      {...state.effects.settings}..removeWhere((setting, _) => setting.effect == effect);

  /// A change to an effect that is on is no longer the picked sound.
  void _changeSettings(
    SoundEffect effect,
    Map<EffectSetting, double> settings, {
    bool isDragged = false,
  }) {
    if (mapEquals(settings, state.effects.settings)) return _saveAgain();
    _change(
      _unpickedIf(
        state.amountOf(effect) != 0,
      ).copyWith(effects: state.effects.copyWith(settings: Map.unmodifiable(settings))),
    );
    if (!isDragged) _settle();
  }

  EffectsState _unpickedIf(bool isSoundChanged) => isSoundChanged ? state.unpicked : state;

  /// Off plays the original, on the same settings again.
  void setOn({required bool isOn}) {
    if (!_isLoaded) return;
    if (isOn == state.effects.isOn) return _saveAgain();
    _change(state.copyWith(effects: state.effects.copyWith(isOn: isOn)));
    unawaited(_speedPitch.playLoans(isPlaying: isOn));
  }

  /// A tap on a chip. It replaces what is set, every knob included: the knobs it does not set go
  /// back to the standard. On the picked one it clears, or while the effects are off switches them on.
  ///
  /// Returns what it replaced if that was not saved as a sound, for [putBack].
  EffectsSnapshot? pickSound(String id) {
    final content = _contentOf(id);
    if (!_isLoaded || content == null) return null;
    if (state.pickedId == id) {
      state.effects.isOn ? clear() : setOn(isOn: true);
      return null;
    }
    final unsaved = _isAnySet && state.pickedId == null ? snapshot : null;
    final own = _ownSounds.byId(id);
    _change(
      EffectsState(effects: content.effects.copyWith(isOn: true), pickedId: id),
      ownSounds: own == null ? null : _ownSounds.withFirst(own),
    );
    unawaited(_speedPitch.lend(content.speedPitch));
    return unsaved;
  }

  /// Everything back to the start; [putBack] takes the answer.
  EffectsSnapshot clear() {
    final cleared = snapshot;
    if (!_isLoaded) return cleared;
    _change(EffectsState(effects: SoundEffects(room: _tuning.startRoom)));
    _deletedSourceId = null;
    unawaited(_speedPitch.giveBack());
    return cleared;
  }

  EffectsSnapshot get snapshot => (state: state, speedPitch: ref.read(speedPitchProvider));

  /// Undo. The user's own speed and pitch are then the ones of now: they can have changed since.
  /// [sounds] are Your sounds from then on, when they change too; the caller then tells of a failure.
  void putBack(EffectsSnapshot before, {OwnSounds? sounds}) {
    // Its sound can be deleted by now.
    final isSourceGone = _contentOf(before.state.sourceId) == null;
    final tells = sounds == null;
    _change(
      isSourceGone ? before.state.withSource() : before.state,
      ownSounds: sounds,
      tells: tells,
    );
    final restored = ref.read(speedPitchProvider).withLoansOf(before.speedPitch);
    unawaited(
      _speedPitch.change(restored.withLoansPlaying(before.state.effects.isOn), tells: tells),
    );
  }

  /// [sound] was saved from what is set: it is the picked one, and the first of Your sounds.
  /// The caller tells when it could not be saved, as in [changeOwnSounds] and [recognise]: see [stored].
  void useSaved(OwnSound sound) => _change(
    state.withSource(pickedId: sound.id),
    ownSounds: _ownSounds.withFirst(sound),
    tells: false,
  );

  /// A renamed or deleted sound. What is set stays as it is, also when its sound is gone.
  void changeOwnSounds(OwnSounds sounds) {
    final id = state.sourceId;
    final isSourceGone = OwnSound.isOwnId(id ?? '') && sounds.byId(id) == null;
    _change(isSourceGone ? state.withSource() : state, ownSounds: sounds, tells: false);
    if (isSourceGone) _deletedSourceId = id;
  }

  /// The sound [id] is back (Undo of Delete): what is set is that sound again, or came from it, unless
  /// another one was picked since, or everything was switched off.
  void recognise(String id) {
    if (_deletedSourceId != id) return;
    _change(_withKnownSource(state.withSource(pickedId: id)), tells: false);
  }

  SoundSpeedPitch get _soundSpeedPitch => ref.read(speedPitchProvider).ofSound;

  bool get _isAnySet => state.isAnyEffectSet || !_soundSpeedPitch.isNone;

  /// While nothing is set, what is heard is the user's own, whatever the switch says.
  bool get _areLoansPlaying => state.effects.isOn || !_isAnySet;

  /// What a tap on the tile Speed makes part of the sound, when the user has no own speed.
  double get lastSpeed => _soundSpeedPitch.speed ?? state.lastSpeed ?? _speedTuning.tileStartSpeed;

  /// As [lastSpeed]. A pitch that follows the speed was not set by the user.
  double get lastPitch =>
      _soundSpeedPitch.pitchSemitones ??
      state.lastPitchSemitones ??
      _speedTuning.tileStartPitch.toDouble();

  SpeedPitchTuning get _speedTuning => ref.read(tuningProvider).speedPitch;

  /// Out of the sound, or into it: the user's own speed if there is one (nothing changes in the ear),
  /// else the last one.
  void toggleSpeed() {
    final heard = ref.read(speedPitchProvider);
    if (_soundSpeedPitch.speed != null) {
      setSoundSpeed(SpeedPitchTuning.normalSpeed);
    } else {
      setSoundSpeed(heard.isSpeedNormal ? lastSpeed : heard.speed);
    }
  }

  /// As [toggleSpeed]. The user's own pitch can come from their speed: then that speed goes into the
  /// sound, or the pitch slider's nearest step when the sound has a speed of its own.
  void togglePitch() {
    final heard = ref.read(speedPitchProvider);
    if (_soundSpeedPitch.pitchHeard != null) {
      _setSoundPitch(SpeedPitchTuning.normalPitchSemitones.toDouble());
    } else if (heard.isPitchNormal) {
      _setSoundPitch(lastPitch);
    } else if (heard.pitchFollowsSpeed && _soundSpeedPitch.speed != null) {
      setSoundPitch(heard.pitchHeard);
    } else if (heard.pitchFollowsSpeed) {
      _changeSpeedPitch(
        (value) => value.withSoundSpeed(heard.speed).withSoundPitchFollowsSpeed(true),
        switchesOn: true,
      );
    } else {
      _setSoundPitch(heard.pitchSemitones);
    }
  }

  /// Sets the nearest step to [speed] as the sound's; 1× takes the speed out of the sound and stays
  /// heard. A drag passes the [lastSpeed] from before it as [speedBefore], as in [setAmount], and ends
  /// with [endDrag].
  void setSoundSpeed(num speed, {double? speedBefore}) {
    final next = _speedPitch.snappedSpeed(speed);
    final current = _soundSpeedPitch.speed;
    final isNormal = next == SpeedPitchTuning.normalSpeed;
    final isNothingHeard = !_areLoansPlaying || ref.read(speedPitchProvider).isSpeedNormal;
    if (isNormal ? current == null && isNothingHeard : next == current) return _saveAgain();
    _changeSpeedPitch(
      (value) => value.withSoundSpeed(next),
      switchesOn: !isNormal,
      isDragged: speedBefore != null,
      lastSpeed: isNormal ? speedBefore ?? current : null,
    );
  }

  /// As [setSoundSpeed], for the pitch. It ends Pitch follows speed, so that it is heard.
  void setSoundPitch(num pitchSemitones, {double? pitchBefore}) =>
      _setSoundPitch(_speedPitch.snappedPitch(pitchSemitones), pitchBefore: pitchBefore);

  void _setSoundPitch(double next, {double? pitchBefore}) {
    final sound = _soundSpeedPitch;
    final isNormal = next == SpeedPitchTuning.normalPitchSemitones;
    final isNothingHeard = !_areLoansPlaying || ref.read(speedPitchProvider).isPitchNormal;
    final isSame = isNormal
        ? sound.pitchHeard == null && isNothingHeard
        : next == sound.pitchSemitones;
    if (isSame) return _saveAgain();
    _changeSpeedPitch(
      (value) => value.withSoundPitch(next),
      switchesOn: !isNormal,
      isDragged: pitchBefore != null,
      lastPitch: isNormal ? pitchBefore ?? sound.pitchSemitones : null,
    );
  }

  /// Goes with the sound's speed: without one it does nothing.
  void setSoundPitchFollowsSpeed({required bool isOn}) {
    final sound = _soundSpeedPitch;
    if (sound.speed == null || isOn == sound.pitchFollowsSpeed) return;
    _changeSpeedPitch((value) => value.withSoundPitchFollowsSpeed(isOn), switchesOn: true);
  }

  void _changeSpeedPitch(
    SpeedPitch Function(SpeedPitch value) change, {
    required bool switchesOn,
    bool isDragged = false,
    double? lastSpeed,
    double? lastPitch,
  }) {
    if (!_isLoaded) return;
    final isPlaying = _areLoansPlaying || switchesOn;
    final changed = change(
      ref.read(speedPitchProvider).withLoansPlaying(true),
    ).withLoansPlaying(isPlaying);
    _change(
      _unpickedIf(changed.ofSound != _soundSpeedPitch).copyWith(
        effects: state.effects.copyWith(isOn: state.effects.isOn || switchesOn),
        lastSpeed: lastSpeed,
        lastPitchSemitones: lastPitch,
      ),
    );
    unawaited(_speedPitch.change(changed, save: !isDragged));
    if (!isDragged) _settle();
  }

  /// The user's own speed, from the sheet "Speed and pitch" while the sound sets none or is switched
  /// off. Both sheets and the sound's values stay apart this way.
  void setOwnSpeed(double speed, {bool save = true}) =>
      unawaited(_speedPitch.setSpeed(speed, save: save, areLoansPlaying: _areLoansPlaying));

  /// As [setOwnSpeed].
  void setOwnPitch(num pitchSemitones, {bool save = true}) => unawaited(
    _speedPitch.setPitch(pitchSemitones, save: save, areLoansPlaying: _areLoansPlaying),
  );

  /// As [setOwnSpeed]. It can take a pitch of the sound out of the ear, which then changes the sound.
  void setOwnPitchFollowsSpeed({required bool isOn}) {
    final before = _soundSpeedPitch;
    unawaited(_speedPitch.setPitchFollowsSpeed(isOn: isOn, areLoansPlaying: _areLoansPlaying));
    if (!_isLoaded || _soundSpeedPitch == before) return;
    _change(state.unpicked);
    _settle();
  }

  /// With nothing left of the sound, the bar with Clear is gone: a speed moved to 1× is then the
  /// user's own, not a loan that nothing could give back. And there is no sound left that it came from.
  /// With everything back as the sound has it, that sound is the picked one again.
  void _settle({bool tells = true}) {
    if (!_isLoaded) return;
    if (_isAnySet) {
      if (state.startedFromId == null) return;
      final known = _withKnownSource(state);
      if (known != state) _change(known, tells: tells);
      return;
    }
    _deletedSourceId = null;
    if (state.startedFromId != null) _change(state.withSource(), tells: tells);
    final value = ref.read(speedPitchProvider);
    if (value.settled != value) unawaited(_speedPitch.change(value.settled, tells: tells));
  }

  /// The same value set again: it plays already, but may still be missing on the disk.
  void _saveAgain() {
    if (!_isLoaded) return;
    _change(state);
    if (_saves.isUnsaved(SoundSave.speedPitch)) {
      unawaited(_speedPitch.change(ref.read(speedPitchProvider)));
    }
  }

  /// What could not be saved before is written with it.
  void _change(EffectsState next, {OwnSounds? ownSounds, bool tells = true}) {
    final before = state;
    if (ownSounds != null) ref.read(ownSoundsProvider.notifier)._hold(ownSounds);
    state = next;
    if (next.sourceId != null) _deletedSourceId = null;
    if (next.effects != before.effects || _saves.isUnsaved(SoundSave.effects)) {
      unawaited(_sent = _send(next.effects));
    }
    final isStoreStale =
        ownSounds != null ||
        next.copyWith(effects: before.effects) != before ||
        // One more try at a time: a drag changes many times a second.
        (_saves.isUnsaved(SoundSave.effectsMemory) && _storesRunning == 0);
    if (isStoreStale) {
      // Who needs to know asks for [stored].
      _stored = _store(next, ownSounds, tells: tells)..ignore();
    }
  }

  Future<void> _store(EffectsState next, OwnSounds? ownSounds, {required bool tells}) async {
    _storesRunning++;
    try {
      await ref.read(effectsStoreProvider).save(next, ownSounds: ownSounds);
      _saves.worked(SoundSave.effectsMemory);
    } on Exception catch (error) {
      _saves.failed(SoundSave.effectsMemory, error, tells: tells);
      rethrow;
    } finally {
      _storesRunning--;
    }
  }

  /// Never waits for the call before: the service takes them in order, also many per second.
  Future<void> _send(SoundEffects effects) async {
    try {
      await ref.read(effectsServiceProvider).save(effects);
    } on PlatformException catch (error) {
      _saves.failed(SoundSave.effects, error);
      return;
    }
    unawaited(_noteSave());
  }

  /// Apart from [sent]: the service writes a moment after it plays, and nobody waits for that. One
  /// question at a time, also during a drag; the last one is asked after the last change.
  Future<void> _noteSave() async {
    _isChangedWhileWaiting = true;
    if (_isWaitingForSave) return;
    _isWaitingForSave = true;
    final service = ref.read(effectsServiceProvider);
    while (_isChangedWhileWaiting) {
      _isChangedWhileWaiting = false;
      try {
        await service.whenSaved();
        _saves.worked(SoundSave.effects);
      } on PlatformException catch (error) {
        _saves.failed(SoundSave.effects, error);
      }
    }
    _isWaitingForSave = false;
  }
}

final effectsProvider = NotifierProvider<EffectsController, EffectsState>(EffectsController.new);

/// See [EffectsController.areSettingsChanged].
final areEffectSettingsChangedProvider = Provider.autoDispose.family<bool, SoundEffect>((
  ref,
  effect,
) {
  ref
    ..watch(ownSoundsProvider)
    // Not the amounts: they change all the time during a drag.
    ..watch(
      effectsProvider.select(
        (state) => (state.effects.settings, state.effects.room, state.sourceId),
      ),
    );
  return ref.read(effectsProvider.notifier).areSettingsChanged(effect);
});

final effectsSummaryProvider = Provider<EffectsSummary>(
  (ref) => EffectsSummary.of(
    ref.watch(effectsProvider),
    ref.watch(speedPitchProvider.select((value) => value.ofSound)),
    ref.watch(ownSoundsProvider),
  ),
);

/// Whether a song sounds different from its file now, the equalizer aside.
final isSoundChangedProvider = Provider<bool>(
  (ref) =>
      ref.watch(effectsSummaryProvider.select((summary) => summary.isPlaying)) ||
      !ref.watch(speedPitchProvider.select((value) => value.isNormal)),
);
