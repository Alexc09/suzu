import 'dart:math';

import 'package:flutter/material.dart' hide RepeatMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/duration_format.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/shuffle/shuffle_choice.dart';
import '../../core/shuffle/shuffle_kind_icon.dart';
import '../../core/shuffle/shuffle_kind_name.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../platform/models.dart';
import 'now_playing_host.dart';
import 'now_playing_view_model.dart';

/// The seek bar with times below (spec §2 "Seek bar"). Announces "1:11 of 5:41".
class NowPlayingSeekBar extends ConsumerStatefulWidget {
  const NowPlayingSeekBar({super.key, this.isThin = false, this.gapAbove = 14});

  /// The space above the track (`.seek` padding-top): 14, 28 in Minimal, 6 in lyrics mode. The
  /// seek bar's touch area reaches into it.
  final double gapAbove;

  /// Minimal style: a 3 high track and a 16 high thumb (`.player.st-minimal .seek-*`).
  final bool isThin;

  @override
  ConsumerState<NowPlayingSeekBar> createState() => _NowPlayingSeekBarState();
}

class _NowPlayingSeekBarState extends ConsumerState<NowPlayingSeekBar> {
  /// Spec §2 "Seek bar": the track is 6 high in a 24 high area, the thumb 4 × 24.
  static const double _trackHeight = 6;
  static const double _thinTrackHeight = 3;
  static const double _areaHeight = 24;
  static const double _thumbWidth = 4;
  static const double _thinThumbHeight = 16;

  /// `.seek { padding: 14px 8px 0 }`: the bar sits 8 inside the page padding.
  static const double _sideInset = AppSpacing.sm;

  /// `.seek-times { margin-top: 4px }`.
  static const double _timesGap = AppSpacing.xs;

  /// Where the thumb is while the user drags it; null when not dragging.
  double? _dragMs;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final positionMs = ref.watch(
      nowPlayingPlayerStateProvider.select((s) => s.value?.positionMs ?? 0),
    );
    final durationMs = ref.watch(
      nowPlayingPlayerStateProvider.select((s) => s.value?.durationMs ?? 0),
    );
    final maxMs = durationMs <= 0 ? 1.0 : durationMs.toDouble();
    final shownMs = (_dragMs ?? positionMs.toDouble()).clamp(0.0, maxMs);
    final position = formatSongDuration(Duration(milliseconds: shownMs.round()));
    // The length the Library and Song info show (review R1-A04: the player's own length can be
    // a few ms shorter, so a 40 s song read 0:39 here and 0:40 there).
    final songId = ref.watch(nowPlayingSongIdProvider);
    final libraryMs = songId == null
        ? null
        : ref.watch(nowPlayingSongProvider(songId).select((s) => s.value?.song.durationMs));
    final duration = formatSongDuration(
      Duration(milliseconds: (libraryMs ?? 0) > 0 ? libraryMs! : durationMs),
    );
    final timeStyle = Theme.of(context).textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final trackTop = widget.gapAbove;
    // The slider takes taps over at least 48 dp: from the gap above down over the times.
    final sliderHeight = max(trackTop + _areaHeight, AppSizes.minTouchTarget);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _sideInset),
      child: Stack(
        children: [
          ExcludeSemantics(
            child: Padding(
              padding: EdgeInsets.only(top: trackTop + _areaHeight + _timesGap),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(position, style: timeStyle),
                  Text(duration, style: timeStyle),
                ],
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: sliderHeight,
            child: Semantics(
              label: l10n.nowPlayingSeek,
              value: l10n.nowPlayingSeekValue(position, duration),
              // The 2024 Material 3 look: a 4 dp vertical bar thumb, as spec §2 "Seek bar" draws.
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  year2023: false,
                  trackHeight: widget.isThin ? _thinTrackHeight : _trackHeight,
                  padding: EdgeInsets.only(
                    top: trackTop,
                    bottom: sliderHeight - trackTop - _areaHeight,
                  ),
                  thumbSize: WidgetStatePropertyAll(
                    Size(_thumbWidth, widget.isThin ? _thinThumbHeight : _areaHeight),
                  ),
                ),
                child: Slider(
                  value: shownMs,
                  max: maxMs,
                  onChanged: durationMs <= 0 ? null : (value) => setState(() => _dragMs = value),
                  onChangeEnd: (value) {
                    setState(() => _dragMs = null);
                    ref
                        .read(nowPlayingActionsProvider)
                        .seekTo(Duration(milliseconds: value.round()));
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// How the play controls look in each Now playing style.
enum NowPlayingControlsLook {
  /// Previous and Next on a tonal circle (Big cover, Blurred cover).
  normal,

  /// Minimal: Previous and Next without the circle.
  plain,

  /// Lyrics first, in lyrics mode: 56 circles with 28 icons and an 84 × 60 Play.
  compact,
}

/// Shuffle · Previous · Play/Pause · Next · Repeat (spec §4.10 item 6), spread over the width
/// (`.np-controls { justify-content: space-between }`).
class NowPlayingControls extends ConsumerWidget {
  const NowPlayingControls({super.key, this.look = NowPlayingControlsLook.normal});

  final NowPlayingControlsLook look;

  static const double _skipSize = 64;
  static const double _skipIconSize = 32;
  static const double _playWidth = 96;
  static const double _playHeight = 72;
  static const double _playIconSize = 38;
  static const double _compactSkipSize = 56;
  static const double _compactSkipIconSize = 28;
  static const double _compactPlayWidth = 84;
  static const double _compactPlayHeight = 60;
  static const double _playRadiusPlaying = 22;
  static const double _playRadiusPaused = 36;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    // Read at tap time: the actions provider is auto-dispose, so a copy kept from build is gone.
    NowPlayingActions actions() => ref.read(nowPlayingActionsProvider);
    final isPlaying = ref.watch(
      nowPlayingPlayerStateProvider.select((s) => s.value?.isPlaying ?? false),
    );
    final repeatMode = ref.watch(
      nowPlayingPlayerStateProvider.select((s) => s.value?.repeatMode ?? RepeatMode.off),
    );
    final shuffleKind = ref.watch(nowPlayingSessionProvider.select((s) => s.shuffleKind));
    final isCompact = look == NowPlayingControlsLook.compact;
    final skipSize = isCompact ? _compactSkipSize : _skipSize;
    final skipIconSize = isCompact ? _compactSkipIconSize : _skipIconSize;
    final skipColor = look == NowPlayingControlsLook.plain
        ? Colors.transparent
        : colors.surfaceContainer;
    final isRepeatOn = repeatMode != RepeatMode.off;
    final buttons = [
      _ShuffleButton(
        kind: shuffleKind,
        onTap: () => ref.read(nowPlayingHostProvider).toggleShuffle(),
        onLongPress: () => ref.read(nowPlayingHostProvider).chooseShuffle(context),
      ),
      _CircleButton(
        size: skipSize,
        color: skipColor,
        tooltip: l10n.previous,
        icon: Icon(AppIcons.skipPrevious, size: skipIconSize, fill: 1, color: colors.onSurface),
        onPressed: () => actions().previous(),
      ),
      Semantics(
        button: true,
        label: isPlaying ? l10n.pause : l10n.play,
        excludeSemantics: true,
        child: Material(
          color: colors.primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(isPlaying ? _playRadiusPlaying : _playRadiusPaused),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => actions().playPause(),
            child: SizedBox(
              width: isCompact ? _compactPlayWidth : _playWidth,
              height: isCompact ? _compactPlayHeight : _playHeight,
              child: Icon(
                isPlaying ? AppIcons.pause : AppIcons.playArrow,
                size: _playIconSize,
                fill: 1,
                color: colors.onPrimary,
              ),
            ),
          ),
        ),
      ),
      _CircleButton(
        size: skipSize,
        color: skipColor,
        tooltip: l10n.next,
        icon: Icon(AppIcons.skipNext, size: skipIconSize, fill: 1, color: colors.onSurface),
        onPressed: () => actions().next(),
      ),
      IconButton(
        onPressed: () => actions().cycleRepeat(),
        tooltip: switch (repeatMode) {
          RepeatMode.off => l10n.nowPlayingRepeatOff,
          RepeatMode.all => l10n.nowPlayingRepeatAll,
          RepeatMode.one => l10n.nowPlayingRepeatOne,
        },
        style: IconButton.styleFrom(backgroundColor: isRepeatOn ? colors.secondaryContainer : null),
        icon: Icon(
          repeatMode == RepeatMode.one ? AppIcons.repeatOne : AppIcons.repeat,
          color: isRepeatOn ? colors.onSecondaryContainer : colors.onSurface,
        ),
      ),
    ];
    final playWidth = isCompact ? _compactPlayWidth : _playWidth;
    final widths = [AppSizes.iconButton, skipSize, playWidth, skipSize, AppSizes.iconButton];
    // Each button may take its share of the width by its own width; spare width goes between
    // them. On a column narrower than the buttons (landscape) each one shrinks to fit.
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final (index, button) in buttons.indexed)
          Flexible(
            flex: widths[index].round(),
            child: FittedBox(fit: BoxFit.scaleDown, child: button),
          ),
      ],
    );
  }
}

class _CircleButton extends StatelessWidget {
  const _CircleButton({
    required this.size,
    required this.color,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final double size;
  final Color color;
  final String tooltip;
  final Widget icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      style: IconButton.styleFrom(backgroundColor: color),
      icon: icon,
    ),
  );
}

/// Now playing's shuffle button (design 2026-12-05, `#npShuffle`): a tap turns plain Shuffle
/// on or off, a long-press opens the Shuffle sheet. Off is a plain icon; on adds a tonal circle;
/// Shuffle by similarity adds a small `auto_awesome` badge too.
class _ShuffleButton extends StatelessWidget {
  const _ShuffleButton({required this.kind, required this.onTap, required this.onLongPress});

  final ShuffleKind kind;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  /// The badge sits inside the circle here (CSS `#npShuffle .shf-badge`: right 8, top 8, 14).
  static const double _badgeInset = 8;
  static const double _badgeSize = 14;

  /// The glyph makes room for the badge.
  static const Offset _glyphShift = Offset(-2, 2);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isOn = kind != ShuffleKind.off;
    final iconColor = isOn ? colors.onSecondaryContainer : colors.onSurface;
    return Semantics(
      container: true,
      button: true,
      toggled: isOn,
      label: l10n.shuffleButtonTooltip(shuffleKindName(l10n, kind)),
      onLongPressHint: l10n.shuffleMoreWays,
      child: Material(
        color: isOn ? colors.secondaryContainer : Colors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          child: SizedBox.square(
            dimension: AppSizes.iconButton,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // The plain shuffle glyph; the badge below is placed in the circle instead.
                Transform.translate(
                  offset: kind == ShuffleKind.similarity ? _glyphShift : Offset.zero,
                  child: ShuffleKindIcon(kind: ShuffleKind.random, color: iconColor),
                ),
                if (kind == ShuffleKind.similarity)
                  Positioned(
                    right: _badgeInset,
                    top: _badgeInset,
                    child: Icon(AppIcons.autoAwesome, size: _badgeSize, fill: 1, color: iconColor),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
