import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/glass/glass.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/speed_pitch/speed_pitch_format.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/config/tuning.dart';
import '../../../data/playback/speed_pitch_controller.dart';
import '../../../data/providers.dart';
import '../../../data/sound/effects_controller.dart';
import 'middle_tile.dart';
import 'tile_ground.dart';

/// Speed, Pitch and Pitch follows speed as a part of the sound. What the sound doesn't set shows the
/// user's own value ("0.8×, your own"), so this sheet never shows another speed than the one heard.
class SpeedPitchTiles extends ConsumerStatefulWidget {
  const SpeedPitchTiles({super.key, required this.isOneColumn});

  /// Large text upright.
  final bool isOneColumn;

  static const double _gap = 8;

  @override
  ConsumerState<SpeedPitchTiles> createState() => _SpeedPitchTilesState();
}

class _SpeedPitchTilesState extends ConsumerState<SpeedPitchTiles> {
  /// What a tap goes back to when this drag ends in the middle.
  double _speedBefore = SpeedPitchTuning.normalSpeed;
  double _pitchBefore = 0;

  EffectsController get _controller => ref.read(effectsProvider.notifier);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tuning = ref.watch(tuningProvider.select((tuning) => tuning.speedPitch));
    final effects = ref.watch(tuningProvider.select((tuning) => tuning.effects));
    final heard = ref.watch(speedPitchProvider);
    final isOff = ref.watch(effectsSummaryProvider.select((summary) => summary.isOff));
    final sound = heard.ofSound;
    final format = SpeedPitchFormat(l10n);
    // As near as Stereo width holds its original.
    final width = effects.rangeOf(SoundEffect.stereoWidth);
    final catchShare = effects.widthCatch / (width.max - width.min);

    String words(double? value, double heard, double normal, String Function(double) format) {
      if (value != null && value != normal) return format(value);
      return heard == normal ? l10n.effectsOff : l10n.effectsYourOwn(format(heard));
    }

    const normalSpeed = SpeedPitchTuning.normalSpeed;
    final normalPitch = SpeedPitchTuning.normalPitchSemitones.toDouble();
    final speedWords = words(sound.speed, heard.speed, normalSpeed, format.speed);
    final pitchWords = words(sound.pitchHeard, heard.pitchHeard, normalPitch, format.pitch);
    final speed = MiddleTile(
      icon: AppIcons.speed,
      name: l10n.speedPitchSpeed,
      scale: MiddleScale(min: tuning.minSpeed, normal: normalSpeed, max: tuning.maxSpeed),
      step: tuning.speedStep,
      bigStep: tuning.bigSpeedStep,
      catchShare: catchShare,
      setValue: sound.speed,
      heardValue: heard.speed,
      words: speedWords,
      spokenWords: (next) => next == null
          ? speedWords
          : words(ref.read(speedPitchProvider.notifier).snappedSpeed(next), 1, 1, format.speed),
      onTap: () => _controller.toggleSpeed(),
      onDragStart: () => _speedBefore = _controller.lastSpeed,
      onDrag: (value) => _controller.setSoundSpeed(value, speedBefore: _speedBefore),
      onDragEnd: () => _controller.endDrag(),
      onStep: (value) => _controller.setSoundSpeed(value),
    );
    final pitch = MiddleTile(
      icon: AppIcons.graphicEq,
      name: l10n.speedPitchPitch,
      scale: MiddleScale(
        min: tuning.minPitchSemitones.toDouble(),
        normal: normalPitch,
        max: tuning.maxPitchSemitones.toDouble(),
      ),
      step: 1,
      bigStep: tuning.bigPitchStep.toDouble(),
      catchShare: catchShare,
      setValue: sound.pitchHeard,
      heardValue: heard.pitchHeard,
      words: pitchWords,
      spokenWords: (next) => next == null
          ? (sound.pitchFollowsSpeed ? l10n.effectsPitchFollowing(pitchWords) : pitchWords)
          : words(ref.read(speedPitchProvider.notifier).snappedPitch(next), 0, 0, format.pitch),
      onTap: () => _controller.togglePitch(),
      onDragStart: () => _pitchBefore = _controller.lastPitch,
      onDrag: (value) => _controller.setSoundPitch(value, pitchBefore: _pitchBefore),
      onDragEnd: () => _controller.endDrag(),
      onStep: (value) => _controller.setSoundPitch(value),
    );
    final hasSpeed = sound.speed != null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.listSide,
        0,
        AppSpacing.listSide,
        AppSpacing.sm,
      ),
      child: Column(
        spacing: SpeedPitchTiles._gap,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Dimming(
            isDimmed: isOff,
            child: widget.isOneColumn
                ? Column(
                    spacing: SpeedPitchTiles._gap,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [speed, pitch],
                  )
                : IntrinsicHeight(
                    child: Row(
                      spacing: SpeedPitchTiles._gap,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: speed),
                        Expanded(child: pitch),
                      ],
                    ),
                  ),
          ),
          Dimming(
            isDimmed: isOff || !hasSpeed,
            child: _PitchFollowsSpeed(
              isOn: hasSpeed ? sound.pitchFollowsSpeed : heard.pitchFollowsSpeed,
              onChanged: hasSpeed
                  ? (isOn) => _controller.setSoundPitchFollowsSpeed(isOn: isOn)
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}

/// The switch, as wide as both tiles. It does nothing until the sound sets a speed ([onChanged] null).
class _PitchFollowsSpeed extends StatelessWidget {
  const _PitchFollowsSpeed({required this.isOn, required this.onChanged});

  final bool isOn;
  final ValueChanged<bool>? onChanged;

  static const double _minHeight = 64;
  static const double _linesGap = 2;
  static const EdgeInsets _padding = EdgeInsets.symmetric(horizontal: 14, vertical: 10);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final onChanged = this.onChanged;
    final onTap = onChanged == null ? null : () => onChanged(!isOn);
    final hint = onChanged == null ? l10n.effectsSetSpeedFirst : l10n.speedPitchFollowsSpeedHint;
    final radius = BorderRadius.circular(TileGround.radius);
    return Semantics(
      container: true,
      toggled: isOn,
      enabled: onTap != null,
      label: '${l10n.speedPitchFollowsSpeed}\n$hint',
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: TileGround.emptyColor(context),
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          // The user wants no highlight while something is pressed.
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _minHeight),
            child: Padding(
              padding: _padding,
              child: Row(
                spacing: AppSpacing.md,
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: _linesGap,
                      children: [
                        Text(
                          l10n.speedPitchFollowsSpeed,
                          style: AppEffectsText.tileName.copyWith(color: colors.onSurface),
                        ),
                        // As high with either line: the tiles below must not move when a speed is set.
                        Stack(
                          children: [
                            for (final line in [
                              l10n.effectsSetSpeedFirst,
                              l10n.speedPitchFollowsSpeedHint,
                            ])
                              Visibility.maintain(
                                visible: line == hint,
                                child: Text(
                                  line,
                                  style: AppEffectsText.barLine.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Greyed with the whole row, not by itself.
                  IgnorePointer(
                    ignoring: onChanged == null,
                    child: GlassSwitch(
                      value: isOn,
                      onChanged: onChanged ?? (_) {},
                      surface: colors.surface,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
