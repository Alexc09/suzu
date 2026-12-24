import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/speed_pitch/speed_pitch_format.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/chords/chords_settings.dart';
import '../../../data/playback/speed_pitch_controller.dart';
import '../speed_pitch_sheet.dart';
import 'chord_instrument_wording.dart';
import 'chord_model_sheet.dart';
import 'chords_view_model.dart';
import 'chords_view_sheet.dart';

/// The chips above the chords: the view ("Guitar · capo 2"), Fast or Detailed, and the speed. None without chords.
class ChordsToolChips extends ConsumerWidget {
  const ChordsToolChips({super.key, required this.songId, this.isOneLine = false});

  final int songId;

  /// Where the chips scroll sideways. A [Wrap] leaves out its gaps when a page asks for its width, so
  /// the page would keep the height of a second line.
  final bool isOneLine;

  static const EdgeInsets _padding = EdgeInsets.fromLTRB(AppSpacing.xs, 4, AppSpacing.xs, 2);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasChords = ref.watch(chordsViewProvider(songId).select((view) => view is ChordsReady));
    if (!hasChords) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final model = ref.watch(songChordChoiceProvider(songId).select((choice) => choice?.shown));
    final settings = ref.watch(chordsSettingsProvider);
    final speedPitch = ref.watch(speedPitchProvider);
    final format = SpeedPitchFormat(l10n);
    final view = settings.isOverview
        ? l10n.chordsOverview
        : settings.capo == 0
        ? settings.instrument.label(l10n)
        : l10n.chordsWithCapo(settings.instrument.label(l10n), settings.capo);
    final speed =
        format.chip(
          speed: speedPitch.speed,
          pitchSemitones: speedPitch.pitchHeard,
          isSpeedNormal: speedPitch.isSpeedNormal,
          isPitchNormal: speedPitch.isPitchNormal,
        ) ??
        format.speed(speedPitch.speed);
    final chips = [
      _MenuChip(
        label: view,
        semanticLabel: l10n.chordsViewChip(view),
        onTap: () => showChordsViewSheet(context),
      ),
      if (model != null)
        _MenuChip(
          label: model.label(l10n),
          semanticLabel: l10n.chordsModelChip(model.label(l10n)),
          onTap: () => showChordModelSheet(context, ref, songId),
        ),
      _MenuChip(
        label: speed,
        icon: AppIcons.speed,
        semanticLabel: '${l10n.speedPitchTitle}: $speed',
        onTap: () => showSpeedPitchSheet(context),
      ),
    ];
    return Padding(
      padding: _padding,
      child: isOneLine
          ? Row(mainAxisSize: MainAxisSize.min, spacing: AppSpacing.sm, children: chips)
          : Wrap(spacing: AppSpacing.sm, children: chips),
    );
  }
}

/// A chip that opens a sheet. 32 high with a 48 high tap area.
class _MenuChip extends StatelessWidget {
  const _MenuChip({
    required this.label,
    required this.semanticLabel,
    required this.onTap,
    this.icon,
  });

  final String label;

  /// Before the label.
  final IconData? icon;
  final String semanticLabel;
  final VoidCallback onTap;

  static const double _arrowSize = 18;
  static const EdgeInsets _padding = EdgeInsets.symmetric(vertical: 6, horizontal: AppSpacing.sm);

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: semanticLabel,
    onTap: onTap,
    excludeSemantics: true,
    child: ActionChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 2,
        children: [
          if (icon != null) Icon(icon, size: _arrowSize),
          Flexible(child: Text(label)),
          const Icon(AppIcons.arrowDropDown, size: _arrowSize),
        ],
      ),
      padding: _padding,
      labelStyle: NowPlayingText.chipLabel,
      labelPadding: const EdgeInsetsDirectional.only(start: AppSpacing.xs),
      onPressed: onTap,
    ),
  );
}
