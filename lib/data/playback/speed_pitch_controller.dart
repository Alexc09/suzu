import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/tuning.dart';
import '../providers.dart';
import '../settings/settings_providers.dart';
import '../settings/speed_pitch_store.dart';
import '../sound/sound_saves.dart';
import 'speed_pitch.dart';

export 'speed_pitch.dart';

/// Sends a speed and pitch to the player: one bridge call.
typedef SendSpeedPitch = Future<void> Function(SpeedPitch value);

/// Where the speed and pitch go. lib/app fills it in with the real player; the default sends
/// nothing, so screens and tests without a player still work.
final sendSpeedPitchProvider = Provider<SendSpeedPitch>((ref) => (_) async {});

final speedPitchStoreProvider = Provider<SpeedPitchStore>(
  (ref) => SpeedPitchStore(ref.watch(keyValueSettingsProvider)),
);

/// The session's speed and pitch: the Speed and pitch sheet changes it, the badges show it.
/// Normal until the saved value is read, then the saved one (sent to the player once).
class SpeedPitchController extends Notifier<SpeedPitch> {
  bool _isChangedByUser = false;
  late Future<void> _restored;

  /// The saved value has been read.
  Future<void> get restored => _restored;

  @override
  SpeedPitch build() {
    // Riverpod keeps this object when the provider is invalidated (a restored backup): a change
    // made before must not stop the restored value from being read and sent.
    _isChangedByUser = false;
    unawaited(_restored = _restore());
    return SpeedPitch.normal;
  }

  Future<void> _restore() async {
    final saved = await ref.read(speedPitchStoreProvider).read();
    // A change made while the file was read wins over the saved value.
    if (!ref.mounted || _isChangedByUser) return;
    state = (saved ?? SpeedPitch.normal).snappedTo(_tuning);
    // Sent even when normal: the player service may have outlived the app with other values.
    await ref.read(sendSpeedPitchProvider)(state);
  }

  /// The user's own speed (snapped to a slider step), at once. While a slider is dragged pass
  /// `save: false`, and save once when the drag ends. [areLoansPlaying] is false while the effects
  /// are switched off: the sound then keeps its own speed.
  ///
  /// A sound's speed and pitch are changed through `EffectsController`, which knows the sound.
  Future<void> setSpeed(double speed, {bool save = true, bool areLoansPlaying = true}) =>
      change(state.withOwnSpeed(snappedSpeed(speed), areLoansPlaying: areLoansPlaying), save: save);

  /// Whole semitones: the slider's steps.
  Future<void> setPitch(int pitchSemitones, {bool save = true, bool areLoansPlaying = true}) =>
      change(
        state.withOwnPitch(snappedPitch(pitchSemitones), areLoansPlaying: areLoansPlaying),
        save: save,
      );

  /// The switch "Pitch follows speed" in Speed and pitch.
  Future<void> setPitchFollowsSpeed({required bool isOn, bool areLoansPlaying = true}) =>
      change(state.withOwnPitchFollowsSpeed(isOn, areLoansPlaying: areLoansPlaying));

  /// [sound] plays with its own speed and pitch. The user's own ones come back with [giveBack].
  Future<void> lend(SoundSpeedPitch sound) =>
      change(state.lentTo(snappedSound(sound)).withLoansPlaying(true));

  Future<void> giveBack() => change(state.givenBack);

  /// While the effects are off the user's own values play, and the loans wait.
  Future<void> playLoans({required bool isPlaying, bool tells = true}) =>
      change(state.withLoansPlaying(isPlaying), tells: tells);

  /// The nearest step of the Speed slider.
  double snappedSpeed(num speed) =>
      SpeedPitch(speed: speed.toDouble(), pitchSemitones: 0).snappedTo(_tuning).speed;

  /// The nearest whole semitone of the Pitch slider.
  double snappedPitch(num pitchSemitones) =>
      pitchSemitones.round().clamp(_tuning.minPitchSemitones, _tuning.maxPitchSemitones).toDouble();

  /// [sound] as [lend] plays it: inside today's ranges, which can have been wider when the sound was
  /// saved, and with a speed on the slider's steps. A pitch that followed the speed once is not whole.
  SoundSpeedPitch snappedSound(SoundSpeedPitch sound) {
    final speed = sound.speed == null ? null : snappedSpeed(sound.speed!);
    final pitchSemitones = sound.pitchSemitones == null
        ? null
        : SpeedPitch(
            speed: SpeedPitchTuning.normalSpeed,
            pitchSemitones: sound.pitchSemitones!,
          ).snappedTo(_tuning).pitchSemitones;
    final hasSpeed = speed != null && speed != SpeedPitchTuning.normalSpeed;
    return SoundSpeedPitch(
      speed: hasSpeed ? speed : null,
      pitchSemitones: pitchSemitones == SpeedPitchTuning.normalPitchSemitones
          ? null
          : pitchSemitones,
      pitchFollowsSpeed: hasSpeed && sound.pitchFollowsSpeed,
    );
  }

  /// Plays [next] at once, and saves it unless a drag goes on. It plays on when it can't be saved, as
  /// on a full phone; the user is told, unless [tells] is false.
  Future<void> change(SpeedPitch next, {bool save = true, bool tells = true}) async {
    final saves = ref.read(soundSavesProvider.notifier);
    final store = ref.read(speedPitchStoreProvider);
    _isChangedByUser = true;
    final before = state;
    if (next != before) {
      state = next;
      // One call per change: a slider step, never per song.
      if (next.speed != before.speed || next.pitchHeard != before.pitchHeard) {
        await ref.read(sendSpeedPitchProvider)(next);
      }
    }
    if (!save || !ref.mounted) return;
    try {
      await store.save(state);
      saves.worked(SoundSave.speedPitch);
    } on Exception catch (error) {
      saves.failed(SoundSave.speedPitch, error, tells: tells);
    }
  }

  SpeedPitchTuning get _tuning => ref.read(tuningProvider).speedPitch;
}

final speedPitchProvider = NotifierProvider<SpeedPitchController, SpeedPitch>(
  SpeedPitchController.new,
);
