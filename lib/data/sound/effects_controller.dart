import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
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
typedef ClearedEffects = ({EffectsState state, double? speed, int? pitchSemitones});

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
    final picked = _readyMade(remembered.pickedId);
    state = EffectsState(
      effects: effects,
      pickedId: picked != null && _isSame(picked.effects, effects) ? picked.id : null,
      lastAmounts: remembered.lastAmounts,
    );
    _isLoaded = true;
    // The app can have been closed between the two.
    await speedPitch.playLoans(isPlaying: effects.isOn);
  }

  ReadyMadeSound? _readyMade(String? id) =>
      _tuning.readyMade.where((sound) => sound.id == id).firstOrNull;

  /// Without Reverb its room makes no difference.
  static bool _isSame(SoundEffects a, SoundEffects b) =>
      SoundEffect.values.every((effect) => effect.amountIn(a) == effect.amountIn(b)) &&
      (a.reverb == 0 || a.room == b.room);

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

  void setRoom(ReverbRoom room) {
    if (!_isLoaded || room == state.effects.room) return;
    _change(
      EffectsState(
        effects: state.effects.copyWith(room: room),
        pickedId: state.effects.reverb == 0 ? state.pickedId : null,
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

  /// A tap on a chip. It replaces what is set; on the picked one it clears, or while the effects are
  /// off switches them on.
  void pickReadyMade(String id) {
    final sound = _readyMade(id);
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
    unawaited(_speedPitch.lend(speed: sound.speed, pitchSemitones: sound.pitchSemitones));
  }

  /// Everything back to the start; [undoClear] takes the answer.
  ClearedEffects clear() {
    final speedPitch = ref.read(speedPitchProvider);
    final cleared = (
      state: state,
      speed: speedPitch.speedLoan?.lent,
      pitchSemitones: speedPitch.pitchLoan?.lent,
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
  final picked = tuning.readyMade.where((sound) => sound.id == state.pickedId).firstOrNull;
  return EffectsSummary.of(
    state,
    speedPitch,
    needsSpeed: picked?.speed != null,
    needsPitch: picked?.pitchSemitones != null,
  );
}

/// Whether the playing song is mono: two effects then do little or nothing.
final isSongMonoProvider = StreamProvider.autoDispose<bool>(
  (ref) => ref.watch(effectsServiceProvider).isSongMono,
);
