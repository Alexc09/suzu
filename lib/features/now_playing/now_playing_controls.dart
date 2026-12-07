import 'dart:math';

import 'package:flutter/material.dart' hide RepeatMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/duration_format.dart';
import '../../core/glass/glass.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/shuffle/shuffle_choice.dart';
import '../../core/shuffle/shuffle_kind_icon.dart';
import '../../core/shuffle/shuffle_kind_name.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/pressable.dart';
import '../../platform/models.dart';
import 'now_playing_host.dart';
import 'now_playing_view_model.dart';

/// The seek bar with times below (spec §2 "Seek bar"). Announces "1:11 of 5:41".
class NowPlayingSeekBar extends ConsumerStatefulWidget {
  const NowPlayingSeekBar({super.key, this.gapAbove = 14});

  /// The space above the track (`.seek` padding-top): 14, or 6 in lyrics mode. The
  /// seek bar's touch area reaches into it.
  final double gapAbove;

  @override
  ConsumerState<NowPlayingSeekBar> createState() => _NowPlayingSeekBarState();
}

class _NowPlayingSeekBarState extends ConsumerState<NowPlayingSeekBar> {
  /// Spec §2 "Seek bar": the track is 6 high in a 24 high area, the thumb 4 × 24.
  static const double _trackHeight = 6;
  static const double _areaHeight = 24;
  static const double _thumbWidth = 4;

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
                  trackHeight: _trackHeight,
                  padding: EdgeInsets.only(
                    top: trackTop,
                    bottom: sliderHeight - trackTop - _areaHeight,
                  ),
                  thumbSize: const WidgetStatePropertyAll(Size(_thumbWidth, _areaHeight)),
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

/// Shuffle · Previous · Play/Pause · Next · Repeat in one capsule of glass (design `.lq
/// .np-controls`). Play is solid and stands out of it above and below.
class NowPlayingControls extends ConsumerWidget {
  const NowPlayingControls({super.key});

  static const double _height = 72;
  static const double _sidePadding = 8;
  static const double _skipSize = 64;
  static const double _skipIconSize = 32;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    // Read at tap time: the actions provider is auto-dispose, so a copy kept from build is gone.
    NowPlayingActions actions() => ref.read(nowPlayingActionsProvider);
    final shuffleKind = ref.watch(nowPlayingSessionProvider.select((s) => s.shuffleKind));
    Widget skip(IconData icon, String tooltip, VoidCallback onPressed) => Flexible(
      flex: _skipSize.round(),
      child: SizedBox(
        width: _skipSize,
        height: _skipSize,
        child: IconButton(
          onPressed: onPressed,
          tooltip: tooltip,
          // A narrow screen takes a few dp off the button, not off the icon.
          padding: EdgeInsets.zero,
          icon: Icon(icon, size: _skipIconSize, fill: 1, color: context.colors.onSurface),
        ),
      ),
    );
    return GlassPane(
      kind: GlassKind.playerControls,
      child: SizedBox(
        height: _height,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: _sidePadding),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _ShuffleButton(
                kind: shuffleKind,
                onTap: () => ref.read(nowPlayingHostProvider).toggleShuffle(),
                onLongPress: () => ref.read(nowPlayingHostProvider).chooseShuffle(context),
              ),
              skip(AppIcons.skipPrevious, l10n.previous, () => actions().previous()),
              Flexible(
                flex: _PlayButton.size.width.round(),
                child: _PlayButton(onTap: () => actions().playPause()),
              ),
              skip(AppIcons.skipNext, l10n.next, () => actions().next()),
              _RepeatButton(onTap: () => actions().cycleRepeat()),
            ],
          ),
        ),
      ),
    );
  }
}

/// The circle behind Shuffle and Repeat while they are on (design `#npRepeat.on`).
Color _onCircle(BuildContext context) => context.colors.primary.withValues(alpha: 0.2);

/// Play or Pause (design `.lq .play-btn`): solid primary, wider and flatter while held.
class _PlayButton extends ConsumerWidget {
  const _PlayButton({required this.onTap});

  final VoidCallback onTap;

  static const Size size = Size(92, 80);
  static const BorderRadius _radius = BorderRadius.all(Radius.circular(40));
  static const double _iconSize = 38;
  static const Size _pressedScale = Size(1.05, 0.92);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isPlaying = ref.watch(
      nowPlayingPlayerStateProvider.select((s) => s.value?.isPlaying ?? false),
    );
    return SizedBox(
      width: size.width,
      child: OverflowBox(
        minHeight: size.height,
        maxHeight: size.height,
        child: Semantics(
          button: true,
          label: isPlaying ? l10n.pause : l10n.play,
          excludeSemantics: true,
          onTap: onTap,
          child: Pressable(
            onTap: onTap,
            borderRadius: _radius,
            pressedScale: _pressedScale.height,
            pressedWidthScale: _pressedScale.width,
            child: Ink(
              height: size.height,
              decoration: BoxDecoration(
                color: colors.primary,
                borderRadius: _radius,
                boxShadow: [
                  BoxShadow(
                    color: colors.primary.withValues(alpha: 0.34),
                    offset: const Offset(0, 4),
                    blurRadius: 16,
                  ),
                  BoxShadow(
                    color: GlassTone.of(colors.brightness).hairline(colors),
                    spreadRadius: 0.5,
                  ),
                ],
              ),
              child: Icon(
                isPlaying ? AppIcons.pause : AppIcons.playArrow,
                size: _iconSize,
                fill: 1,
                color: colors.onPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RepeatButton extends ConsumerWidget {
  const _RepeatButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final mode = ref.watch(
      nowPlayingPlayerStateProvider.select((s) => s.value?.repeatMode ?? RepeatMode.off),
    );
    return IconButton(
      onPressed: onTap,
      tooltip: switch (mode) {
        RepeatMode.off => l10n.nowPlayingRepeatOff,
        RepeatMode.all => l10n.nowPlayingRepeatAll,
        RepeatMode.one => l10n.nowPlayingRepeatOne,
      },
      style: IconButton.styleFrom(
        backgroundColor: mode == RepeatMode.off ? null : _onCircle(context),
      ),
      icon: Icon(
        mode == RepeatMode.one ? AppIcons.repeatOne : AppIcons.repeat,
        color: mode == RepeatMode.off
            ? context.colors.onSurface
            : context.colors.onSecondaryContainer,
      ),
    );
  }
}

/// Now playing's shuffle button (design 2026-12-05, `#npShuffle`): a tap turns plain Shuffle
/// on or off, a long-press opens the Shuffle sheet. Off is a plain icon; on adds a tonal circle;
/// Shuffle by similarity adds a small `auto_awesome` badge too.
class _ShuffleButton extends StatelessWidget {
  const _ShuffleButton({required this.kind, required this.onTap, required this.onLongPress});

  final ShuffleKind kind;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  /// The badge sits inside the circle here (CSS `#npShuffle .shf-badge`: right 4, top 4).
  static const double _badgeInset = 4;
  static const double _badgeSize = 13;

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
        color: isOn ? _onCircle(context) : Colors.transparent,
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
                ShuffleKindIcon(kind: ShuffleKind.random, color: iconColor),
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
