import 'package:flutter/foundation.dart';

import '../../platform/models.dart';
import '../config/tuning.dart';
import '../playback/speed_pitch.dart';
import 'sound_effect.dart';

/// The effects as set, without the speed and pitch that a ready-made sound uses: those are loans in
/// [SpeedPitch].
@immutable
class EffectsState {
  const EffectsState({
    this.effects = const SoundEffects(),
    this.pickedId,
    this.lastAmounts = const {},
  });

  /// What the playback service plays.
  final SoundEffects effects;

  /// The ready-made sound picked last, if no effect was changed since.
  final String? pickedId;

  /// What a tap goes back to, for effects that are off and had an amount.
  final Map<SoundEffect, int> lastAmounts;

  int amountOf(SoundEffect effect) => effect.amountIn(effects);

  /// Some of [effect]'s own settings differ from the standard: the tile shows a mark.
  bool hasOwnSettings(SoundEffect effect) =>
      effects.settings.keys.any((setting) => setting.effect == effect && !setting.isHidden);

  @override
  bool operator ==(Object other) =>
      other is EffectsState &&
      other.effects == effects &&
      other.pickedId == pickedId &&
      mapEquals(other.lastAmounts, lastAmounts);

  @override
  int get hashCode => Object.hash(effects, pickedId, lastAmounts.length);
}

/// What the bar, the chips and the player's badge show: which effects are set, not how much. So a
/// drag on a tile rebuilds only that tile.
@immutable
class EffectsSummary {
  const EffectsSummary({
    required this.isOn,
    required this.pickedId,
    required this.hasSpeed,
    required this.hasPitch,
    this.hasPitchFollowsSpeed = false,
    this.isSpedUp = false,
    this.isPitchHigher = false,
    required this.effects,
  });

  /// [needsSpeed], [needsPitch] and [needsPitchFollowsSpeed]: what the picked ready-made sound uses.
  factory EffectsSummary.of(
    EffectsState state,
    SpeedPitch speedPitch, {
    required bool needsSpeed,
    required bool needsPitch,
    bool needsPitchFollowsSpeed = false,
  }) {
    final hasSpeed = speedPitch.speedLoan != null;
    final hasPitch = speedPitch.pitchLoan != null;
    final hasPitchFollowsSpeed = speedPitch.followLoan != null;
    final effects = [
      for (final effect in SoundEffect.values)
        if (state.amountOf(effect) != 0) effect,
    ];
    return EffectsSummary(
      isOn: state.effects.isOn,
      // Speed or pitch changed by hand: it is no longer the picked sound.
      pickedId:
          (needsSpeed && !hasSpeed) ||
              (needsPitch && !hasPitch) ||
              (needsPitchFollowsSpeed && !hasPitchFollowsSpeed)
          ? null
          : state.pickedId,
      hasSpeed: hasSpeed,
      hasPitch: hasPitch,
      hasPitchFollowsSpeed: hasPitchFollowsSpeed,
      isSpedUp: (speedPitch.speedLoan?.lent ?? 0) > SpeedPitchTuning.normalSpeed,
      isPitchHigher: (speedPitch.pitchLoan?.lent ?? 0) > SpeedPitchTuning.normalPitchSemitones,
      effects: effects,
    );
  }

  /// The switch. Nothing is heard while [isAnySet] is false.
  final bool isOn;

  /// The picked ready-made sound.
  final String? pickedId;

  /// A ready-made sound uses the speed, the pitch or the switch Pitch follows speed.
  final bool hasSpeed;
  final bool hasPitch;
  final bool hasPitchFollowsSpeed;

  /// The lent speed is faster than normal ("Sped up", not "Slowed"), the lent pitch higher.
  final bool isSpedUp;
  final bool isPitchHigher;

  /// The effects that are set, in the order of the tiles.
  final List<SoundEffect> effects;

  bool get isAnySet => effects.isNotEmpty || hasSpeed || hasPitch || hasPitchFollowsSpeed;

  /// Set, but switched off to compare.
  bool get isOff => isAnySet && !isOn;

  bool get isPlaying => isAnySet && isOn;

  @override
  bool operator ==(Object other) =>
      other is EffectsSummary &&
      other.isOn == isOn &&
      other.pickedId == pickedId &&
      other.hasSpeed == hasSpeed &&
      other.hasPitch == hasPitch &&
      other.hasPitchFollowsSpeed == hasPitchFollowsSpeed &&
      other.isSpedUp == isSpedUp &&
      other.isPitchHigher == isPitchHigher &&
      listEquals(other.effects, effects);

  @override
  int get hashCode => Object.hash(
    isOn,
    pickedId,
    hasSpeed,
    hasPitch,
    hasPitchFollowsSpeed,
    isSpedUp,
    isPitchHigher,
    Object.hashAll(effects),
  );
}
