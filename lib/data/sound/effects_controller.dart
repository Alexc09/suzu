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

/// What Clear took away.
typedef ClearedEffects = ({
  EffectsState state,
  double? speed,
  double? pitchSemitones,
  bool? pitchFollowsSpeed,
});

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
    state = EffectsState(
      effects: effects,
      pickedId: picked != null && _isSame(picked.effects, effects) ? picked.id : null,
      lastAmounts: remembered.lastAmounts,
    );
    _isLoaded = true;
    // The app can have been closed between the two.
    await speedPitch.playLoans(isPlaying: effects.isOn);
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
      EffectsState(
        effects: effect.withAmount(state.effects, next).copyWith(isOn: wasOn || isSwitchedOn),
        lastAmounts: next != 0
            ? state.lastAmounts
            : {...state.lastAmounts, effect: amountBefore ?? current},
      ),
    );
    if (isSwitchedOn && !wasOn) unawaited(_speedPitch.playLoans(isPlaying: true));
  }

  /// The reverb's own settings start again from the new room's.
  void setRoom(ReverbRoom room) {
    if (!_isLoaded || room == state.effects.room) return;
    _change(
      EffectsState(
        effects: state.effects.copyWith(room: room, settings: _without(SoundEffect.reverb)),
        pickedId: state.effects.reverb == 0 ? state.pickedId : null,
        lastAmounts: state.lastAmounts,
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
      EffectsState(
        effects: state.effects.copyWith(settings: Map.unmodifiable(settings)),
        pickedId: state.amountOf(effect) == 0 ? state.pickedId : null,
        lastAmounts: state.lastAmounts,
      ),
    );
  }

  /// Off plays the original, on the same settings again.
  void setOn({required bool isOn}) {
    if (!_isLoaded || isOn == state.effects.isOn) return;
    _change(
      EffectsState(
        effects: state.effects.copyWith(isOn: isOn),
        pickedId: state.pickedId,
        lastAmounts: state.lastAmounts,
      ),
    );
    unawaited(_speedPitch.playLoans(isPlaying: isOn));
  }

  /// A tap on a chip. It replaces what is set, every knob included: the knobs it does not set go
  /// back to the standard. On the picked one it clears, or while the effects are off switches them on.
  void pickReadyMade(String id) {
    final sound = _tuning.readyMadeOf(id);
    if (!_isLoaded || sound == null) return;
    if (_summaryOf(state, ref.read(speedPitchProvider), _tuning).pickedId == id) {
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
    unawaited(
      _speedPitch.lend(
        speed: sound.speed,
        pitchSemitones: sound.pitchSemitones?.toDouble(),
        pitchFollowsSpeed: sound.pitchFollowsSpeed ? true : null,
      ),
    );
  }

  /// Everything back to the start; [undoClear] takes the answer.
  ClearedEffects clear() {
    final speedPitch = ref.read(speedPitchProvider);
    final cleared = (
      state: state,
      speed: speedPitch.speedLoan?.lent,
      pitchSemitones: speedPitch.pitchLoan?.lent,
      pitchFollowsSpeed: speedPitch.followLoan?.lent,
    );
    if (!_isLoaded) return cleared;
    _change(EffectsState(effects: SoundEffects(room: _tuning.startRoom)));
    unawaited(_speedPitch.giveBack());
    return cleared;
  }

  /// The user's own speed and pitch are then the ones of now: they can have changed since.
  void undoClear(ClearedEffects cleared) {
    _change(cleared.state);
    unawaited(
      _speedPitch.lend(
        speed: cleared.speed,
        pitchSemitones: cleared.pitchSemitones,
        pitchFollowsSpeed: cleared.pitchFollowsSpeed,
        isPlaying: cleared.state.effects.isOn,
      ),
    );
  }

  void _change(EffectsState next) {
    final before = state;
    state = next;
    if (next.effects != before.effects) unawaited(_send(next.effects));
    if (next.pickedId != before.pickedId || next.lastAmounts != before.lastAmounts) {
      unawaited(
        ref.read(effectsStoreProvider).save(pickedId: next.pickedId, lastAmounts: next.lastAmounts),
      );
    }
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
  (ref) => _summaryOf(
    ref.watch(effectsProvider),
    ref.watch(speedPitchProvider),
    ref.watch(tuningProvider).effects,
  ),
);

EffectsSummary _summaryOf(EffectsState state, SpeedPitch speedPitch, EffectsTuning tuning) {
  final picked = tuning.readyMadeOf(state.pickedId);
  return EffectsSummary.of(
    state,
    speedPitch,
    needsSpeed: picked?.speed != null,
    needsPitch: picked?.pitchSemitones != null,
    needsPitchFollowsSpeed: picked?.pitchFollowsSpeed ?? false,
  );
}
