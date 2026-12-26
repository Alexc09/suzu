import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/sheet_message.dart';
import '../../data/config/tuning.dart';
import '../../data/playback/speed_pitch_controller.dart';
import '../../data/sound/effects_controller.dart';
import '../../shared/effects/effects_wording.dart';
import '../../shared/sound/sound_sheet.dart';
import '../../shared/speed_pitch/speed_pitch_block.dart';

/// Opens Speed and pitch (spec §4.15). From Now playing's ⋮ menu and speed badge, the
/// chords' chips, and (through the app) the mini player's badge.
Future<void> showSpeedPitchSheet(BuildContext context) async {
  final page = ScaffoldMessenger.of(context);
  final message = SheetMessage();
  await showAppBottomSheet<void>(
    context: context,
    builder: (_) => SheetMessageScope(
      message: message,
      child: const SoundSheet(child: SpeedPitchSheet()),
    ),
  );
  message.moveToPage(page);
}

/// Two sliders, Speed (0.5–2×) and Pitch (−6 to +6 semitones), each with a Reset button, and
/// between them the switch "Pitch follows speed". Changes play at once; the value is saved when a
/// drag ends. What a sound of "EQ & FX" sets is changed in that sound, the rest is the user's own.
class SpeedPitchSheet extends ConsumerStatefulWidget {
  const SpeedPitchSheet({super.key});

  @override
  ConsumerState<SpeedPitchSheet> createState() => _SpeedPitchSheetState();
}

class _SpeedPitchSheetState extends ConsumerState<SpeedPitchSheet> {
  /// What the sound set when the drag began. A slider that passes 1× or 0 st takes its value out of
  /// the sound for a moment: the drag stays in the sound all the same, and the words stay.
  SoundSpeedPitch? _soundOfDrag;

  /// What a tap on the tile goes back to when the drag ends at 1× or 0 st.
  double _before = 0;

  EffectsController get _effects => ref.read(effectsProvider.notifier);

  SoundSpeedPitch get _sound => _soundOfDrag ?? ref.read(effectsSummaryProvider).playingSpeedPitch;

  void _dragSpeed(double speed) {
    if (_soundOfDrag == null) _before = _effects.lastSpeed;
    _soundOfDrag = _sound;
    _sound.speed == null
        ? _effects.setOwnSpeed(speed, save: false)
        : _effects.setSoundSpeed(speed, speedBefore: _before);
  }

  void _dragPitch(double pitch) {
    if (_soundOfDrag == null) _before = _effects.lastPitch;
    _soundOfDrag = _sound;
    _sound.pitchHeard == null
        ? _effects.setOwnPitch(pitch.round(), save: false)
        : _effects.setSoundPitch(pitch, pitchBefore: _before);
  }

  void _endDrag() {
    setState(() => _soundOfDrag = null);
    _effects.endDrag();
  }

  void _resetSpeed() => _sound.speed == null
      ? _effects.setOwnSpeed(SpeedPitchTuning.normalSpeed)
      : _effects.setSoundSpeed(SpeedPitchTuning.normalSpeed);

  void _resetPitch() => _sound.pitchHeard == null
      ? _effects.setOwnPitch(SpeedPitchTuning.normalPitchSemitones)
      : _effects.setSoundPitch(SpeedPitchTuning.normalPitchSemitones);

  /// The switch goes with the speed.
  void _setPitchFollowsSpeed(bool isOn) => _sound.speed == null
      ? _effects.setOwnPitchFollowsSpeed(isOn: isOn)
      : _effects.setSoundPitchFollowsSpeed(isOn: isOn);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final value = ref.watch(speedPitchProvider);
    final summary = ref.watch(effectsSummaryProvider);
    final wording = EffectsWording(l10n);
    final setBySound = wording.setBySound(
      _soundOfDrag ?? summary.playingSpeedPitch,
      pickedName: summary.pickedId == null ? null : wording.sourceName(summary),
    );
    return BottomSheetFrame(
      title: l10n.speedPitchTitle,
      subtitle: setBySound ?? l10n.speedPitchSubtitle,
      isSubtitleBalanced: setBySound != null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SpeedPitchBlock(
            margin: const EdgeInsets.fromLTRB(
              AppSpacing.listSide,
              AppSpacing.xs,
              AppSpacing.listSide,
              0,
            ),
            speed: value.speed,
            isSpeedChanged: !value.isSpeedNormal,
            pitchHeard: value.pitchHeard,
            isPitchChanged: !value.isPitchNormal,
            pitchFollowsSpeed: value.pitchFollowsSpeed,
            onSpeedChanged: _dragSpeed,
            onPitchChanged: _dragPitch,
            onChangeEnd: _endDrag,
            onResetSpeed: _resetSpeed,
            onResetPitch: _resetPitch,
            onPitchFollowsSpeedChanged: _setPitchFollowsSpeed,
          ),
          Padding(
            // `.why { margin: 12px 24px 4px; gap: 10px; align-items: center }`.
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.md,
              AppSpacing.xl,
              AppSpacing.xs,
            ),
            child: Row(
              children: [
                Icon(AppIcons.info, size: 18, color: colors.onSurfaceVariant),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.speedPitchFooter,
                    style: context.appText.note.copyWith(color: colors.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
