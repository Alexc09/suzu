import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/chords_icon.dart';
import '../../data/chords/chords_settings.dart';
import '../../data/playback/speed_pitch_controller.dart';
import '../../data/sound/effects_controller.dart';
import 'now_playing_menu_seams.dart';
import 'now_playing_host.dart';
import 'now_playing_mode.dart';
import 'speed_pitch_sheet.dart';

/// The quick actions (design `.np-quick`): Add, Queue, EQ & FX (highlighted while effects play), Speed (or Chords, when it is on
/// in Developer options), Lyrics, spread over the width, 4 inside the page padding.
class NowPlayingQuickActions extends ConsumerWidget {
  const NowPlayingQuickActions({
    super.key,
    required this.songId,
    required this.mode,
    required this.onToggle,
  });

  final int songId;
  final NowPlayingMode mode;

  /// The button of a view was pressed.
  final ValueChanged<NowPlayingMode> onToggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final host = ref.read(nowPlayingHostProvider);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        // A narrow column takes a few dp off each.
        children: [
          for (final action in [
            _QuickAction(
              icon: const Icon(AppIcons.playlistAdd),
              label: l10n.nowPlayingAdd,
              semanticLabel: l10n.nowPlayingAddLabel,
              onTap: () =>
                  ref.read(nowPlayingMenuSeamsProvider).openAddToPlaylist?.call(context, songId),
            ),
            _QuickAction(
              icon: const Icon(AppIcons.queueMusic),
              label: l10n.nowPlayingQueue,
              onTap: () => host.openQueue(context),
            ),
            _QuickAction(
              icon: const Icon(AppIcons.equalizer),
              label: l10n.effectsTitle,
              isHighlighted: ref.watch(effectsSummaryProvider.select((s) => s.isPlaying)),
              onTap: () => host.openEffects(context),
            ),
            if (ref.watch(chordsSettingsProvider.select((settings) => settings.isOn)))
              _QuickAction(
                icon: const ChordsIcon(),
                label: l10n.chordsTitle,
                isSelected: mode == NowPlayingMode.chords,
                onTap: () => onToggle(NowPlayingMode.chords),
              )
            else
              const _SpeedQuickAction(),
            _QuickAction(
              icon: const Icon(AppIcons.lyrics),
              label: l10n.nowPlayingLyrics,
              isSelected: mode == NowPlayingMode.lyrics,
              onTap: () => onToggle(NowPlayingMode.lyrics),
            ),
          ])
            Flexible(child: action),
        ],
      ),
    );
  }
}

/// Speed: opens Speed and pitch; highlighted while either is changed (spec §4.10 item 8).
class _SpeedQuickAction extends ConsumerWidget {
  const _SpeedQuickAction();

  @override
  Widget build(BuildContext context, WidgetRef ref) => _QuickAction(
    icon: const Icon(AppIcons.speed),
    label: AppLocalizations.of(context).nowPlayingSpeed,
    semanticLabel: AppLocalizations.of(context).speedPitchTitle,
    isHighlighted: !ref.watch(speedPitchProvider.select((v) => v.isNormal)),
    onTap: () => showSpeedPitchSheet(context),
  );
}

/// A Now playing quick action (spec §4.10 item 8, `.q-btn`): icon 22 over an 11 dp label, 2
/// apart, 60 wide, at least 52 high, radius 14.
class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.semanticLabel,
    this.isHighlighted = false,
    this.isSelected,
  });

  /// Spec §4.10 item 8: each quick action is 60 wide with a 22 dp icon.
  static const double _minWidth = 60;
  static const double _minHeight = 52;
  static const double _iconSize = 22;
  static const double _labelGap = 2;

  /// Five words side by side touch above this.
  static const double _largestLabelScale = 1.6;
  static const BorderRadius _radius = BorderRadius.all(Radius.circular(14));

  final Widget icon;
  final String label;
  final VoidCallback onTap;

  /// What the screen reader says, when it differs from [label] ("Speed and pitch").
  final String? semanticLabel;

  /// A filled `primary` icon and a bold label (Speed while speed or pitch is changed, EQ & FX while
  /// effects play).
  final bool isHighlighted;

  /// For on/off actions (Lyrics, Chords): on gets a `secondaryContainer` background. Null for plain
  /// buttons.
  final bool? isSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isOn = isSelected ?? false;
    return Semantics(
      button: true,
      toggled: isSelected,
      label: semanticLabel ?? label,
      excludeSemantics: true,
      child: Material(
        color: isOn ? colors.secondaryContainer : Colors.transparent,
        borderRadius: _radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: _radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: _minWidth, minHeight: _minHeight),
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconTheme.merge(
                    data: IconThemeData(
                      size: _iconSize,
                      fill: isHighlighted ? 1 : 0,
                      color: isOn
                          ? colors.onSecondaryContainer
                          : isHighlighted
                          ? colors.primary
                          : colors.onSurface,
                    ),
                    child: icon,
                  ),
                  const SizedBox(height: _labelGap),
                  Text(
                    label,
                    textScaler: MediaQuery.textScalerOf(
                      context,
                    ).clamp(maxScaleFactor: _largestLabelScale),
                    style: NowPlayingText.quickLabel.copyWith(
                      color: isOn
                          ? colors.onSecondaryContainer
                          : isHighlighted
                          ? colors.onSurface
                          : colors.onSurfaceVariant,
                      fontWeight: isHighlighted ? FontWeight.w600 : null,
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
