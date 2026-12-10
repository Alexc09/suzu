import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/tuning.dart';
import '../providers.dart';
import '../settings/settings_providers.dart';
import '../settings/speed_pitch_store.dart';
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

  /// Applies [speed] (snapped to a slider step) at once. While a slider is dragged pass
  /// `save: false`, and save once when the drag ends.
  Future<void> setSpeed(double speed, {bool save = true}) =>
      _change(state.withOwnSpeed(_snapped(speed: speed).speed), save: save);

  /// Whole semitones: the slider's steps.
  Future<void> setPitch(int pitchSemitones, {bool save = true}) => _change(
    state.withOwnPitch(_snapped(pitchSemitones: pitchSemitones).pitchSemitones),
    save: save,
  );

  Future<void> resetSpeed() => setSpeed(SpeedPitch.normal.speed);

  Future<void> resetPitch() => setPitch(SpeedPitchTuning.normalPitchSemitones);

  /// A ready-made sound plays with its own [speed] and pitch, where not null. The user's own ones
  /// come back with [giveBack], unless the user sets them by hand meanwhile.
  /// With [isPlaying] false they wait, as in [playLoans]. [pitchFollowsSpeed] lends the pitch of a
  /// record at the lent speed ([SpeedPitch.recordPitchOf]) instead of [pitchSemitones].
  Future<void> lend({
    double? speed,
    double? pitchSemitones,
    bool pitchFollowsSpeed = false,
    bool isPlaying = true,
  }) {
    if (pitchFollowsSpeed && speed != null) {
      pitchSemitones = SpeedPitch.recordPitchOf(_snapped(speed: speed).speed);
    }
    final lent = _snapped(speed: speed, pitchSemitones: pitchSemitones);
    return _change(
      state
          .lentTo(
            speed: speed == null ? null : lent.speed,
            pitchSemitones: pitchSemitones == null ? null : lent.pitchSemitones,
          )
          .withLoansPlaying(isPlaying),
      save: true,
    );
  }

  Future<void> giveBack() => _change(state.givenBack, save: true);

  /// While the effects are off the user's own values play, and the loans wait.
  Future<void> playLoans({required bool isPlaying}) =>
      _change(state.withLoansPlaying(isPlaying), save: true);

  SpeedPitch _snapped({double? speed, num? pitchSemitones}) => SpeedPitch(
    speed: speed ?? state.speed,
    pitchSemitones: pitchSemitones?.toDouble() ?? state.pitchSemitones,
  ).snappedTo(_tuning);

  Future<void> _change(SpeedPitch next, {required bool save}) async {
    _isChangedByUser = true;
    final before = state;
    if (next != before) {
      state = next;
      // One call per change: a slider step, never per song.
      if (next.speed != before.speed || next.pitchSemitones != before.pitchSemitones) {
        await ref.read(sendSpeedPitchProvider)(next);
      }
    }
    if (save) await ref.read(speedPitchStoreProvider).save(state);
  }

  SpeedPitchTuning get _tuning => ref.read(tuningProvider).speedPitch;
}

final speedPitchProvider = NotifierProvider<SpeedPitchController, SpeedPitch>(
  SpeedPitchController.new,
);
