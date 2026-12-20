import 'package:flutter/foundation.dart';

import '../../platform/models.dart';
import '../playback/speed_pitch.dart';
import 'sound_effect.dart';

/// The effects as set, without the speed and pitch of the sound: those are loans in [SpeedPitch]
/// ([SpeedPitch.ofSound]).
@immutable
class EffectsState {
  const EffectsState({
    this.effects = const SoundEffects(),
    this.pickedId,
    this.lastAmounts = const {},
    this.lastSpeed,
    this.lastPitchSemitones,
  });

  /// What the playback service plays.
  final SoundEffects effects;

  /// The ready-made sound picked last, if nothing of it was changed since.
  final String? pickedId;

  /// What a tap goes back to, for effects that are off and had an amount.
  final Map<SoundEffect, int> lastAmounts;

  /// As [lastAmounts], for the tiles Speed and Pitch. Null: they were not set yet.
  final double? lastSpeed;
  final double? lastPitchSemitones;

  int amountOf(SoundEffect effect) => effect.amountIn(effects);

  bool get isAnyEffectSet => SoundEffect.values.any((effect) => amountOf(effect) != 0);

  /// Some of [effect]'s own settings differ from the standard: the tile shows a mark.
  bool hasOwnSettings(SoundEffect effect) =>
      effects.settings.keys.any((setting) => setting.effect == effect && !setting.isHidden);

  EffectsState copyWith({
    SoundEffects? effects,
    Map<SoundEffect, int>? lastAmounts,
    double? lastSpeed,
    double? lastPitchSemitones,
  }) => EffectsState(
    effects: effects ?? this.effects,
    pickedId: pickedId,
    lastAmounts: lastAmounts ?? this.lastAmounts,
    lastSpeed: lastSpeed ?? this.lastSpeed,
    lastPitchSemitones: lastPitchSemitones ?? this.lastPitchSemitones,
  );

  /// Something of the sound was changed, so it is no longer the picked one.
  EffectsState get unpicked => EffectsState(
    effects: effects,
    lastAmounts: lastAmounts,
    lastSpeed: lastSpeed,
    lastPitchSemitones: lastPitchSemitones,
  );

  @override
  bool operator ==(Object other) =>
      other is EffectsState &&
      other.effects == effects &&
      other.pickedId == pickedId &&
      mapEquals(other.lastAmounts, lastAmounts) &&
      other.lastSpeed == lastSpeed &&
      other.lastPitchSemitones == lastPitchSemitones;

  @override
  int get hashCode =>
      Object.hash(effects, pickedId, lastAmounts.length, lastSpeed, lastPitchSemitones);
}

/// What the bar, the chips and the player's badge show: which effects are set, not how much, and the
/// sound's speed and pitch. So a drag on an effect's tile rebuilds only that tile.
@immutable
class EffectsSummary {
  const EffectsSummary({
    required this.isOn,
    required this.pickedId,
    required this.speedPitch,
    required this.effects,
  });

  factory EffectsSummary.of(EffectsState state, SoundSpeedPitch speedPitch) => EffectsSummary(
    isOn: state.effects.isOn,
    pickedId: state.pickedId,
    speedPitch: speedPitch,
    effects: [
      for (final effect in SoundEffect.values)
        if (state.amountOf(effect) != 0) effect,
    ],
  );

  /// The switch. Nothing is heard while [isAnySet] is false.
  final bool isOn;

  /// The picked ready-made sound.
  final String? pickedId;

  /// What the sound sets, also while it is switched off.
  final SoundSpeedPitch speedPitch;

  /// The effects that are set, in the order of the tiles.
  final List<SoundEffect> effects;

  bool get isAnySet => effects.isNotEmpty || !speedPitch.isNone;

  /// Set, but switched off to compare.
  bool get isOff => isAnySet && !isOn;

  bool get isPlaying => isAnySet && isOn;

  /// The speed and pitch that are heard because the sound sets them: a change to them anywhere changes
  /// the sound.
  SoundSpeedPitch get playingSpeedPitch => isOn ? speedPitch : SoundSpeedPitch.none;

  @override
  bool operator ==(Object other) =>
      other is EffectsSummary &&
      other.isOn == isOn &&
      other.pickedId == pickedId &&
      other.speedPitch == speedPitch &&
      listEquals(other.effects, effects);

  @override
  int get hashCode => Object.hash(isOn, pickedId, speedPitch, Object.hashAll(effects));
}
