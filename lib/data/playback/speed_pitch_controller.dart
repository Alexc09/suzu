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

  @override
  SpeedPitch build() {
    unawaited(_restore());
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
      _change(state.copyWith(speed: speed), save: save);

  Future<void> setPitch(int pitchSemitones, {bool save = true}) =>
      _change(state.copyWith(pitchSemitones: pitchSemitones), save: save);

  Future<void> resetSpeed() => setSpeed(SpeedPitch.normal.speed);

  Future<void> resetPitch() => setPitch(SpeedPitch.normal.pitchSemitones);

  Future<void> _change(SpeedPitch wanted, {required bool save}) async {
    _isChangedByUser = true;
    final next = wanted.snappedTo(_tuning);
    if (next != state) {
      state = next;
      // One call per change: a slider step, never per song.
      await ref.read(sendSpeedPitchProvider)(next);
    }
    if (save) await ref.read(speedPitchStoreProvider).save(state);
  }

  SpeedPitchTuning get _tuning => ref.read(tuningProvider).speedPitch;
}

final speedPitchProvider = NotifierProvider<SpeedPitchController, SpeedPitch>(
  SpeedPitchController.new,
);
