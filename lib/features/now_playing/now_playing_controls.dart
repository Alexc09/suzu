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
  const NowPlayingSeekBar({super.key});

  @override
  ConsumerState<NowPlayingSeekBar> createState() => _NowPlayingSeekBarState();
}

class _NowPlayingSeekBarState extends ConsumerState<NowPlayingSeekBar> {
  /// Spec §2 "Seek bar": the track is 6 high.
  static const double _trackHeight = 6;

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
    final position = formatSongDuration(
      Duration(milliseconds: shownMs.round()),
    );
    final duration = formatSongDuration(Duration(milliseconds: durationMs));
    final timeStyle = Theme.of(context).textTheme.labelMedium?.copyWith(
      color: colors.onSurfaceVariant,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Column(
      children: [
        Semantics(
          label: l10n.nowPlayingSeek,
          value: l10n.nowPlayingSeekValue(position, duration),
          // The 2024 Material 3 look: a 4 dp vertical bar thumb, as spec §2 "Seek bar" draws.
          child: SliderTheme(
            data: SliderTheme.of(
              context,
            ).copyWith(year2023: false, trackHeight: _trackHeight),
            child: Slider(
              value: shownMs,
              max: maxMs,
              onChanged: durationMs <= 0
                  ? null
                  : (value) => setState(() => _dragMs = value),
              onChangeEnd: (value) {
                setState(() => _dragMs = null);
                ref
                    .read(nowPlayingActionsProvider)
                    .seekTo(Duration(milliseconds: value.round()));
              },
            ),
          ),
        ),
        ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(position, style: timeStyle),
                Text(duration, style: timeStyle),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Shuffle · Previous · Play/Pause · Next · Repeat (spec §4.10 item 6).
class NowPlayingControls extends ConsumerWidget {
  const NowPlayingControls({super.key});

  static const double _skipSize = 64;
  static const double _playWidth = 96;
  static const double _playHeight = 72;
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
      nowPlayingPlayerStateProvider.select(
        (s) => s.value?.repeatMode ?? RepeatMode.off,
      ),
    );
    final shuffleKind = ref.watch(
      nowPlayingSessionProvider.select((s) => s.shuffleKind),
    );
    final onState = colors.secondaryContainer;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ShuffleButton(
            kind: shuffleKind,
            onTap: () => ref.read(nowPlayingHostProvider).toggleShuffle(),
            onLongPress: () =>
                ref.read(nowPlayingHostProvider).chooseShuffle(context),
          ),
          const SizedBox(width: 8),
          _CircleButton(
            size: _skipSize,
            color: colors.surfaceContainer,
            tooltip: l10n.previous,
            icon: Icon(
              AppIcons.skipPrevious,
              size: 32,
              fill: 1,
              color: colors.onSurface,
            ),
            onPressed: () => actions().previous(),
          ),
          const SizedBox(width: 12),
          Semantics(
            button: true,
            label: isPlaying ? l10n.pause : l10n.play,
            excludeSemantics: true,
            child: Material(
              color: colors.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(
                  isPlaying ? _playRadiusPlaying : _playRadiusPaused,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => actions().playPause(),
                child: SizedBox(
                  width: _playWidth,
                  height: _playHeight,
                  child: Icon(
                    isPlaying ? AppIcons.pause : AppIcons.playArrow,
                    size: 38,
                    fill: 1,
                    color: colors.onPrimary,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          _CircleButton(
            size: _skipSize,
            color: colors.surfaceContainer,
            tooltip: l10n.next,
            icon: Icon(
              AppIcons.skipNext,
              size: 32,
              fill: 1,
              color: colors.onSurface,
            ),
            onPressed: () => actions().next(),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: () => actions().cycleRepeat(),
            tooltip: switch (repeatMode) {
              RepeatMode.off => l10n.nowPlayingRepeatOff,
              RepeatMode.all => l10n.nowPlayingRepeatAll,
              RepeatMode.one => l10n.nowPlayingRepeatOne,
            },
            style: IconButton.styleFrom(
              backgroundColor: repeatMode == RepeatMode.off ? null : onState,
            ),
            icon: Icon(
              repeatMode == RepeatMode.one
                  ? AppIcons.repeatOne
                  : AppIcons.repeat,
            ),
          ),
        ],
      ),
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
  const _ShuffleButton({
    required this.kind,
    required this.onTap,
    required this.onLongPress,
  });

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
    final iconColor = isOn
        ? colors.onSecondaryContainer
        : colors.onSurfaceVariant;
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
                ShuffleKindIcon(kind: ShuffleKind.random, color: iconColor),
                if (kind == ShuffleKind.similarity)
                  Positioned(
                    right: _badgeInset,
                    top: _badgeInset,
                    child: Icon(
                      AppIcons.autoAwesome,
                      size: _badgeSize,
                      fill: 1,
                      color: iconColor,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
