import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/speed_pitch/speed_pitch_format.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/config/tuning.dart';
import '../../../data/playback/speed_pitch_controller.dart';
import '../../../data/sound/effects_controller.dart';
import '../../../shared/speed_pitch/speed_pitch_block.dart';
import 'tile_ground.dart';

/// Speed, Pitch follows speed and Pitch as a part of the sound: the player's sliders (user,
/// 2026-12-21: "Use the sliders"). They show what the sound sets: "1×" and "0 st" when it sets
/// none. Moving away from 1× / 0 st puts the value in the sound, back on it (or Reset) takes it out.
/// While the user's own speed or pitch plays instead, a line above says so, so the sheet never hides
/// the speed that is heard.
class SpeedPitchSliders extends ConsumerStatefulWidget {
  const SpeedPitchSliders({super.key});

  @override
  ConsumerState<SpeedPitchSliders> createState() => _SpeedPitchSlidersState();
}

class _SpeedPitchSlidersState extends ConsumerState<SpeedPitchSliders> {
  /// What the sound had when this drag began; null between drags.
  double? _speedBefore;
  double? _pitchBefore;

  EffectsController get _controller => ref.read(effectsProvider.notifier);

  void _dragSpeed(double speed) {
    _speedBefore ??= _controller.lastSpeed;
    _controller.setSoundSpeed(speed, speedBefore: _speedBefore);
  }

  void _dragPitch(double pitch) {
    _pitchBefore ??= _controller.lastPitch;
    _controller.setSoundPitch(pitch, pitchBefore: _pitchBefore);
  }

  void _endDrag() {
    _speedBefore = null;
    _pitchBefore = null;
    _controller.endDrag();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final heard = ref.watch(speedPitchProvider);
    final isOff = ref.watch(effectsSummaryProvider.select((summary) => summary.isOff));
    final sound = heard.ofSound;
    final setsSpeed = sound.speed != null;
    final soundPitch = sound.pitchHeard;
    final follows = setsSpeed && sound.pitchFollowsSpeed;
    final ownLine = isOff ? null : _ownLine(SpeedPitchFormat(l10n), heard, sound);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (ownLine != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.textSide,
              0,
              AppSpacing.textSide,
              AppSpacing.sm,
            ),
            child: Text(
              ownLine,
              style: context.appText.note.copyWith(color: colors.onSurfaceVariant),
            ),
          ),
        Dimming(
          isDimmed: isOff,
          child: SpeedPitchBlock(
            margin: const EdgeInsets.fromLTRB(
              AppSpacing.listSide,
              0,
              AppSpacing.listSide,
              AppSpacing.sm,
            ),
            speed: sound.speed ?? SpeedPitchTuning.normalSpeed,
            isSpeedChanged: setsSpeed,
            pitchHeard: soundPitch ?? SpeedPitchTuning.normalPitchSemitones.toDouble(),
            isPitchChanged: soundPitch != null && !follows,
            pitchFollowsSpeed: follows,
            onSpeedChanged: _dragSpeed,
            onPitchChanged: _dragPitch,
            onChangeEnd: _endDrag,
            onResetSpeed: () => _controller.setSoundSpeed(SpeedPitchTuning.normalSpeed),
            onResetPitch: () =>
                _controller.setSoundPitch(SpeedPitchTuning.normalPitchSemitones),
            onPitchFollowsSpeedChanged: setsSpeed
                ? (isOn) => _controller.setSoundPitchFollowsSpeed(isOn: isOn)
                : null,
            pitchFollowsSpeedHint: setsSpeed ? null : l10n.effectsSetSpeedFirst,
          ),
        ),
      ],
    );
  }

  /// "Playing at your own speed 0.8×…" while the user's own speed or pitch plays and the sound
  /// sets none. A pitch that follows the user's own speed is said by the speed.
  String? _ownLine(SpeedPitchFormat format, SpeedPitch heard, SoundSpeedPitch sound) {
    final l10n = AppLocalizations.of(context);
    final ownSpeed = sound.speed == null && !heard.isSpeedNormal ? heard.speed : null;
    final ownPitch = sound.pitchHeard == null && !heard.isPitchNormal && !heard.pitchFollowsSpeed
        ? heard.pitchHeard
        : null;
    return switch ((ownSpeed, ownPitch)) {
      (final speed?, final pitch?) => l10n.effectsOwnSpeedPitchPlaying(
        format.speed(speed),
        format.pitch(pitch),
      ),
      (final speed?, null) => l10n.effectsOwnSpeedPlaying(format.speed(speed)),
      (null, final pitch?) => l10n.effectsOwnPitchPlaying(format.pitch(pitch)),
      (null, null) => null,
    };
  }
}
