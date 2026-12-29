import 'package:flutter/foundation.dart';

import '../../platform/models.dart';
import '../playback/speed_pitch.dart';
import 'own_sound.dart';
import 'sound_effect.dart';

/// The effects as set, without the speed and pitch of the sound: those are loans in [SpeedPitch]
/// ([SpeedPitch.ofSound]).
@immutable
class EffectsState {
  const EffectsState({
    this.effects = const SoundEffects(),
    this.pickedId,
    this.startedFromId,
    this.lastAmounts = const {},
    this.lastSpeed,
    this.lastPitchSemitones,
  }) : assert(pickedId == null || startedFromId == null, 'A picked sound is not changed.');

  /// What the playback service plays.
  final SoundEffects effects;

  /// The sound picked or saved last, ready-made or own, if nothing of it was changed since.
  final String? pickedId;

  /// The sound that was picked before something of it was changed ("Nightcore, changed").
  final String? startedFromId;

  /// The sound this is, or came from.
  String? get sourceId => pickedId ?? startedFromId;

  /// What a tap goes back to, for effects that are off and had an amount.
  final Map<SoundEffect, int> lastAmounts;

  /// As [lastAmounts], for the tiles Speed and Pitch. Null: they were not set yet.
  final double? lastSpeed;
  final double? lastPitchSemitones;

  int amountOf(SoundEffect effect) => effect.amountIn(effects);

  bool get isAnyEffectSet => SoundEffect.values.any((effect) => amountOf(effect) != 0);

  /// Some of [effect]'s own settings differ from the standard: "Standard sound" has something to do.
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
    startedFromId: startedFromId,
    lastAmounts: lastAmounts ?? this.lastAmounts,
    lastSpeed: lastSpeed ?? this.lastSpeed,
    lastPitchSemitones: lastPitchSemitones ?? this.lastPitchSemitones,
  );

  /// Something of the sound was changed, so it is no longer the picked one.
  EffectsState get unpicked => withSource(startedFromId: sourceId);

  /// With neither id, it was set by hand.
  EffectsState withSource({String? pickedId, String? startedFromId}) => EffectsState(
    effects: effects,
    pickedId: pickedId,
    startedFromId: startedFromId,
    lastAmounts: lastAmounts,
    lastSpeed: lastSpeed,
    lastPitchSemitones: lastPitchSemitones,
  );

  @override
  bool operator ==(Object other) =>
      other is EffectsState &&
      other.effects == effects &&
      other.pickedId == pickedId &&
      other.startedFromId == startedFromId &&
      mapEquals(other.lastAmounts, lastAmounts) &&
      other.lastSpeed == lastSpeed &&
      other.lastPitchSemitones == lastPitchSemitones;

  @override
  int get hashCode => Object.hash(
    effects,
    pickedId,
    startedFromId,
    lastAmounts.length,
    lastSpeed,
    lastPitchSemitones,
  );
}

/// What the button beside Clear does with what is set.
enum SaveMode {
  /// Set by hand, or changed from a ready-made sound: it can only become a new sound.
  saveNew,

  /// A ready-made sound as it is.
  copy,

  /// One of Your sounds, changed: into it, or a new one.
  saveChanges,

  /// One of Your sounds as it is saved, or nothing is set.
  nothingNew,
}

/// What the bar, the chips and the player's badge show: which effects are set, not how much, and the
/// sound's speed and pitch. So a drag on an effect's tile rebuilds only that tile.
@immutable
class EffectsSummary {
  const EffectsSummary({
    required this.isOn,
    required this.pickedId,
    required this.startedFromId,
    required this.ownName,
    required this.speedPitch,
    required this.effects,
  });

  factory EffectsSummary.of(EffectsState state, SoundSpeedPitch speedPitch, OwnSounds ownSounds) =>
      EffectsSummary(
        isOn: state.effects.isOn,
        pickedId: state.pickedId,
        startedFromId: state.startedFromId,
        ownName: ownSounds.byId(state.sourceId)?.name,
        speedPitch: speedPitch,
        effects: [
          for (final effect in SoundEffect.values)
            if (state.amountOf(effect) != 0) effect,
        ],
      );

  /// The switch. Nothing is heard while [isAnySet] is false.
  final bool isOn;

  /// See [EffectsState.pickedId].
  final String? pickedId;

  /// See [EffectsState.startedFromId].
  final String? startedFromId;

  String? get sourceId => pickedId ?? startedFromId;

  /// The name of [sourceId] when it is one of Your sounds; the ready-made ones are named in the ARB
  /// file.
  final String? ownName;

  /// What the sound sets, also while it is switched off.
  final SoundSpeedPitch speedPitch;

  /// The effects that are set, in the order of the tiles.
  final List<SoundEffect> effects;

  bool get isAnySet => effects.isNotEmpty || !speedPitch.isNone;

  /// Set, but switched off to compare.
  bool get isOff => isAnySet && !isOn;

  bool get isPlaying => isAnySet && isOn;

  SaveMode get saveMode => switch ((pickedId, startedFromId)) {
    _ when !isAnySet => SaveMode.nothingNew,
    (final id?, _) => OwnSound.isOwnId(id) ? SaveMode.nothingNew : SaveMode.copy,
    (_, final id?) when OwnSound.isOwnId(id) => SaveMode.saveChanges,
    _ => SaveMode.saveNew,
  };

  /// The speed and pitch that are heard because the sound sets them: a change to them anywhere changes
  /// the sound.
  SoundSpeedPitch get playingSpeedPitch => isOn ? speedPitch : SoundSpeedPitch.none;

  @override
  bool operator ==(Object other) =>
      other is EffectsSummary &&
      other.isOn == isOn &&
      other.pickedId == pickedId &&
      other.startedFromId == startedFromId &&
      other.ownName == ownName &&
      other.speedPitch == speedPitch &&
      listEquals(other.effects, effects);

  @override
  int get hashCode =>
      Object.hash(isOn, pickedId, startedFromId, ownName, speedPitch, Object.hashAll(effects));
}
