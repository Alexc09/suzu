import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/speed_pitch/speed_badge.dart';
import '../../core/speed_pitch/speed_pitch_format.dart';
import '../../data/playback/speed_pitch_controller.dart';
import 'speed_pitch_sheet.dart';

/// Now playing's head badge ("1.25× · +2 st"); nothing while speed and pitch are normal.
class NowPlayingSpeedBadge extends ConsumerWidget {
  const NowPlayingSpeedBadge({super.key, required this.placeholder, this.isStacked = false});

  /// Speed over pitch: at large text beside the FX badge.
  final bool isStacked;

  /// Shown instead of the badge while speed and pitch are normal.
  final Widget placeholder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(speedPitchProvider);
    final text = SpeedPitchFormat(AppLocalizations.of(context)).badge(
      speed: value.speed,
      pitchSemitones: value.pitchSemitones,
      isSpeedNormal: value.isSpeedNormal,
      isPitchNormal: value.isPitchNormal,
    );
    if (text == null) return placeholder;
    return SpeedBadge(text: text, isStacked: isStacked, onTap: () => showSpeedPitchSheet(context));
  }
}
