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
import 'sound_effect.dart';

export 'effects_state.dart';
export 'sound_effect.dart';

final effectsStoreProvider = Provider<EffectsStore>(
  (ref) => EffectsStore(ref.watch(keyValueSettingsProvider)),
);

extension on ReadyMadeSound {
  SoundSpeedPitch get speedPitch => SoundSpeedPitch(
    speed: speed,
    pitchSemitones: pitchSemitones?.toDouble(),
    pitchFollowsSpeed: pitchFollowsSpeed,
  );
}

/// What Clear took away.
typedef ClearedEffects = ({EffectsState state, SpeedPitch speedPitch});

/// The sound effects for every song and output (the sheet "EQ & FX", the player's badge).
class EffectsController extends Notifier<EffectsState> {
  /// Until the saved effects are read, for a moment at the start, a tap would replace them.
  bool _isLoaded = false;

  /// Only the last of several reads counts.
  int _readCount = 0;

  @override
  EffectsState build() {
    unawaited(reloadSaved());
    return EffectsState(effects: SoundEffects(room: _tuning.startRoom));
  }

  EffectsTuning get _tuning => ref.read(tuningProvider).effects;
  SpeedPitchController get _speedPitch => ref.read(speedPitchProvider.notifier);

  /// Also after a restored backup, which replaces the effects.
  Future<void> reloadSaved() async {
    final read = ++_readCount;
    _isLoaded = false;
    var effects = SoundEffects(room: _tuning.startRoom);
    try {
      effects = await ref.read(effectsServiceProvider).read();
    } on PlatformException catch (error) {
      debugPrint('The sound effects could not be read: $error');
    }
    if (!ref.mounted) return;
    final remembered = await ref.read(effectsStoreProvider).read();
    if (!ref.mounted) return;
    final speedPitch = _speedPitch;
    await speedPitch.restored;
    if (!ref.mounted || read != _readCount) return;
    final picked = _tuning.readyMadeOf(remembered.pickedId);
    final isStillPicked =
        picked != null &&
        _isSame(picked.effects, effects) &&
        speedPitch.snappedSound(picked.speedPitch) == _soundSpeedPitch;
    state = (isStillPicked ? remembered : remembered.unpicked).copyWith(effects: effects);
    _isLoaded = true;
    // The app can have been closed between the two.
    await speedPitch.playLoans(isPlaying: effects.isOn);
    if (ref.mounted) _settle();
  }

  /// Without Reverb its room makes no difference, and an effect that is off has no say with its settings.
  static bool _isSame(SoundEffects a, SoundEffects b) =>
      SoundEffect.values.every((effect) => effect.amountIn(a) == effect.amountIn(b)) &&
      (a.reverb == 0 || a.room == b.room) &&
      EffectSetting.values.every(
        (setting) => setting.effect.amountIn(a) == 0 || a.settings[setting] == b.settings[setting],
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
    if (!_isLoaded || next == current) return;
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
    if (!_isLoaded || room == state.effects.room) return;
    _change(
      _unpickedIf(state.effects.reverb != 0).copyWith(
        effects: state.effects.copyWith(room: room, settings: _without(SoundEffect.reverb)),
      ),
    );
  }

  /// The value [setting] plays with: its own, or the standard (the reverb's is its room's).
  double settingOf(EffectSetting setting) =>
      state.effects.settings[setting] ?? _tuning.settingOf(setting).standardIn(state.effects.room);

  /// Sets one of an effect's own settings to the nearest step, also while the effect is off (it waits
  /// for it). The standard value is kept as no setting at all.
  void setSetting(EffectSetting setting, num value) {
    if (!_isLoaded) return;
    final tuning = _tuning.settingOf(setting);
    final next = tuning.snapped(value);
    final settings = {...state.effects.settings}..remove(setting);
    if (next != tuning.standardIn(state.effects.room)) settings[setting] = next;
    _changeSettings(setting.effect, settings);
  }

  /// "Standard sound": [effect]'s settings back to the standard; its amount stays.
  void resetSettings(SoundEffect effect) {
    if (!_isLoaded) return;
    _changeSettings(effect, _without(effect));
  }

  Map<EffectSetting, double> _without(SoundEffect effect) =>
      {...state.effects.settings}..removeWhere((setting, _) => setting.effect == effect);

  /// A change to an effect that is on is no longer the picked ready-made sound.
  void _changeSettings(SoundEffect effect, Map<EffectSetting, double> settings) {
    if (mapEquals(settings, state.effects.settings)) return;
    _change(
      _unpickedIf(
        state.amountOf(effect) != 0,
      ).copyWith(effects: state.effects.copyWith(settings: Map.unmodifiable(settings))),
    );
  }

  EffectsState _unpickedIf(bool isSoundChanged) => isSoundChanged ? state.unpicked : state;

  /// Off plays the original, on the same settings again.
  void setOn({required bool isOn}) {
    if (!_isLoaded || isOn == state.effects.isOn) return;
    _change(state.copyWith(effects: state.effects.copyWith(isOn: isOn)));
    unawaited(_speedPitch.playLoans(isPlaying: isOn));
  }

  /// A tap on a chip. It replaces what is set, every knob included: the knobs it does not set go
  /// back to the standard. On the picked one it clears, or while the effects are off switches them on.
  void pickReadyMade(String id) {
    final sound = _tuning.readyMadeOf(id);
    if (!_isLoaded || sound == null) return;
    if (state.pickedId == id) {
      state.effects.isOn ? clear() : setOn(isOn: true);
      return;
    }
    _change(
      EffectsState(
        effects: sound.effects.copyWith(
          isOn: true,
          room: sound.effects.reverb == 0 ? _tuning.startRoom : null,
        ),
        pickedId: id,
      ),
    );
    unawaited(_speedPitch.lend(sound.speedPitch));
  }

  /// Everything back to the start; [undoClear] takes the answer.
  ClearedEffects clear() {
    final cleared = (state: state, speedPitch: ref.read(speedPitchProvider));
    if (!_isLoaded) return cleared;
    _change(EffectsState(effects: SoundEffects(room: _tuning.startRoom)));
    unawaited(_speedPitch.giveBack());
    return cleared;
  }

  /// The user's own speed and pitch are then the ones of now: they can have changed since.
  void undoClear(ClearedEffects cleared) {
    _change(cleared.state);
    final restored = ref.read(speedPitchProvider).withLoansOf(cleared.speedPitch);
    unawaited(_speedPitch.change(restored.withLoansPlaying(cleared.state.effects.isOn)));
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

  /// As [toggleSpeed]. The user's own pitch can come from their speed: then that goes into the sound.
  void togglePitch() {
    final heard = ref.read(speedPitchProvider);
    if (_soundSpeedPitch.pitchHeard != null) {
      _setSoundPitch(SpeedPitchTuning.normalPitchSemitones.toDouble());
    } else if (heard.isPitchNormal) {
      _setSoundPitch(lastPitch);
    } else if (heard.pitchFollowsSpeed) {
      setSoundSpeed(heard.speed);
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
    if (isNormal ? current == null && isNothingHeard : next == current) return;
    _changeSpeedPitch(
      (value) => value.withSoundSpeed(next),
      switchesOn: !isNormal,
      isDragged: speedBefore != null,
      lastSpeed: isNormal ? speedBefore ?? current : null,
    );
  }

  /// As [setSoundSpeed], in whole semitones. It ends Pitch follows speed, so that it is heard.
  void setSoundPitch(num pitchSemitones, {double? pitchBefore}) =>
      _setSoundPitch(_speedPitch.snappedPitch(pitchSemitones), pitchBefore: pitchBefore);

  void _setSoundPitch(double next, {double? pitchBefore}) {
    final sound = _soundSpeedPitch;
    final isNormal = next == SpeedPitchTuning.normalPitchSemitones;
    final isNothingHeard = !_areLoansPlaying || ref.read(speedPitchProvider).isPitchNormal;
    final isSame = isNormal
        ? sound.pitchHeard == null && isNothingHeard
        : next == sound.pitchSemitones;
    if (isSame) return;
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
  void setOwnPitch(int pitchSemitones, {bool save = true}) => unawaited(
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
  /// user's own, not a loan that nothing could give back.
  void _settle() {
    if (!_isLoaded) return;
    final value = ref.read(speedPitchProvider);
    if (!_isAnySet && value.settled != value) unawaited(_speedPitch.change(value.settled));
  }

  void _change(EffectsState next) {
    final before = state;
    state = next;
    if (next.effects != before.effects) unawaited(_send(next.effects));
    final isStoreStale = next.copyWith(effects: before.effects) != before;
    if (isStoreStale) unawaited(ref.read(effectsStoreProvider).save(next));
  }

  /// Never waits for the call before: the service takes them in order, also many per second.
  Future<void> _send(SoundEffects effects) async {
    try {
      await ref.read(effectsServiceProvider).save(effects);
    } on PlatformException catch (error) {
      debugPrint('The sound effects could not be set: $error');
    }
  }
}

final effectsProvider = NotifierProvider<EffectsController, EffectsState>(EffectsController.new);

final effectsSummaryProvider = Provider<EffectsSummary>(
  (ref) => EffectsSummary.of(
    ref.watch(effectsProvider),
    ref.watch(speedPitchProvider.select((value) => value.ofSound)),
  ),
);
