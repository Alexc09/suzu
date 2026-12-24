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
import '../../core/widgets/focus_only_overlay.dart';
import '../../core/widgets/min_touch_target.dart';
import '../../core/widgets/pressable.dart';
import '../../platform/models.dart';
import 'now_playing_host.dart';
import 'now_playing_view_model.dart';

/// The song length bar (design §1f "Glass drop") with the times below. Announces "1:11 of 5:41".
class NowPlayingSeekBar extends ConsumerStatefulWidget {
  const NowPlayingSeekBar({super.key, this.gapAbove = 14, this.betweenTimes});

  /// The space above the track (`.seek` padding-top): 14, or 6 in lyrics mode. The
  /// seek bar's touch area reaches into it.
  final double gapAbove;

  /// One quiet line in the free room between the two times. It must not be higher than they are.
  final Widget? betweenTimes;

  @override
  ConsumerState<NowPlayingSeekBar> createState() => _NowPlayingSeekBarState();
}

class _NowPlayingSeekBarState extends ConsumerState<NowPlayingSeekBar> {
  /// `.seek-track`: the line's area.
  static const double _areaHeight = 24;

  /// `.seek { padding: 14px 8px 0 }`: the line sits 8 inside the page padding.
  static const double _sideInset = AppSpacing.sm;

  /// The drop's centre is the exact place in the song, so it reaches half its width past the line.
  static final double _sliderSide = _sideInset - GlassSliderValues.drop.width / 2;

  /// `.seek-times { margin-top: 4px }`.
  static const double _timesGap = AppSpacing.xs;

  /// Where the thumb is while the user drags it; null when not dragging.
  double? _dragMs;

  /// The song the drag began in. When another one starts meanwhile, the drag is over: the new song
  /// must not jump to a place meant for the old one.
  int? _dragSongId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final positionMs = ref.watch(
      nowPlayingPlayerStateProvider.select((s) => s.value?.positionMs ?? 0),
    );
    final playerMs = ref.watch(
      nowPlayingPlayerStateProvider.select((s) => s.value?.durationMs ?? 0),
    );
    final songId = ref.watch(nowPlayingSongIdProvider);
    // The length the Library and Song info show (review R1-A04: the player's own length can be
    // a few ms shorter, so a 40 s song read 0:39 here and 0:40 there).
    final libraryMs = songId == null
        ? 0
        : ref.watch(songRowProvider(songId).select((song) => song.value?.durationMs)) ?? 0;
    // The player learns the length of some files only near their end. While nobody knows it, the
    // time still counts up and the bar stays at the start.
    final durationMs = playerMs > 0 ? playerMs : libraryMs;
    final hasLength = durationMs > 0;
    final maxMs = hasLength ? durationMs.toDouble() : 1.0;
    final dragMs = songId == _dragSongId ? _dragMs : null;
    final shownMs = hasLength ? (dragMs ?? positionMs.toDouble()).clamp(0.0, maxMs) : 0.0;
    final duration = formatSongDuration(
      Duration(milliseconds: libraryMs > 0 ? libraryMs : durationMs),
    );
    // At the bar's end (a song played to the end of the queue) both times agree: the player's
    // shorter length would read 0:11 of 0:12.
    final position = hasLength && shownMs >= maxMs
        ? duration
        : formatSongDuration(Duration(milliseconds: hasLength ? shownMs.round() : positionMs));
    final timeStyle = Theme.of(context).textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final isDragging = dragMs != null;
    final bar = Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          // The slider is 48 high, with the line in its middle.
          top: widget.gapAbove + (_areaHeight - AppSizes.minTouchTarget) / 2,
          left: _sliderSide,
          right: _sliderSide,
          // One node: the name from here, the value and the moves from the slider.
          child: MergeSemantics(
            child: Semantics(
              label: l10n.nowPlayingSeek,
              child: GlassSlider.songLength(
                semanticFormatterCallback: (ms) => hasLength
                    ? l10n.nowPlayingSeekValue(
                        formatSongDuration(Duration(milliseconds: ms.round())),
                        duration,
                      )
                    : position,
                value: shownMs,
                max: maxMs,
                onChangeStart: (_) => _dragSongId = songId,
                onChanged: hasLength ? (value) => setState(() => _dragMs = value) : null,
                onChangeEnd: (value) {
                  setState(() => _dragMs = null);
                  if (ref.read(nowPlayingSongIdProvider) != _dragSongId) return;
                  ref.read(nowPlayingActionsProvider).seekTo(Duration(milliseconds: value.round()));
                },
              ),
            ),
          ),
        ),
        // Over the slider, whose touch area reaches into the line between the times.
        Padding(
          padding: EdgeInsets.fromLTRB(
            _sideInset,
            widget.gapAbove + _areaHeight + _timesGap,
            _sideInset,
            0,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _Time(
                child: Text(
                  position,
                  style: isDragging
                      ? timeStyle?.copyWith(color: colors.onSurface, fontWeight: FontWeight.w700)
                      : timeStyle,
                ),
              ),
              if (widget.betweenTimes case final line?) Expanded(child: line),
              _Time(child: Text(duration, style: timeStyle)),
            ],
          ),
        ),
      ],
    );
    return SideTouchReach(reach: -_sliderSide, child: bar);
  }
}

/// One of the times under the bar. Touches go through it to the slider, which also says the times.
class _Time extends StatelessWidget {
  const _Time({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(child: ExcludeSemantics(child: child));
}

enum NowPlayingControlsSize {
  normal(height: 72, sidePadding: 8, skip: 64, skipIcon: 32, play: Size(92, 80)),

  /// Beside the seek bar, under the chords in landscape (`.ch-land .np-controls`).
  slim(height: 56, sidePadding: 4, skip: 48, skipIcon: 28, play: Size(72, 56));

  const NowPlayingControlsSize({
    required this.height,
    required this.sidePadding,
    required this.skip,
    required this.skipIcon,
    required this.play,
  });

  final double height;
  final double sidePadding;
  final double skip;
  final double skipIcon;
  final Size play;

  static const double slimWidth = 304;
}

/// Shuffle · Previous · Play/Pause · Next · Repeat in one capsule of glass (design `.lq
/// .np-controls`). Play is solid and stands out of it above and below.
class NowPlayingControls extends ConsumerWidget {
  const NowPlayingControls({super.key, this.size = NowPlayingControlsSize.normal});

  final NowPlayingControlsSize size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    // Read at tap time: the actions provider is auto-dispose, so a copy kept from build is gone.
    NowPlayingActions actions() => ref.read(nowPlayingActionsProvider);
    final shuffleKind = ref.watch(nowPlayingSessionProvider.select((s) => s.shuffleKind));
    Widget skip(IconData icon, String tooltip, VoidCallback onPressed) => Flexible(
      flex: size.skip.round(),
      child: SizedBox(
        width: size.skip,
        height: size.skip,
        child: IconButton(
          onPressed: onPressed,
          tooltip: tooltip,
          // A narrow screen takes a few dp off the button, not off the icon.
          padding: EdgeInsets.zero,
          icon: Icon(icon, size: size.skipIcon, fill: 1, color: context.colors.onSurface),
        ),
      ),
    );
    return GlassPane(
      kind: GlassKind.playerControls,
      child: SizedBox(
        height: size.height,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: size.sidePadding),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _ShuffleButton(
                kind: shuffleKind,
                onTap: () => ref.read(nowPlayingHostProvider).tapShuffle(),
                onLongPress: () => ref.read(nowPlayingHostProvider).chooseShuffle(context),
              ),
              skip(AppIcons.skipPrevious, l10n.previous, () => actions().previous()),
              Flexible(
                flex: size.play.width.round(),
                child: _PlayButton(size: size.play, onTap: () => actions().playPause()),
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

/// Shuffle and Repeat change only their icon (user, 2026-12-19): no circle while they are on and
/// none while pressed. On is the primary colour.
Color _modeIconColor(BuildContext context, {required bool isOn}) =>
    isOn ? context.colors.primary : context.colors.onSurface;

/// Play or Pause (design `.lq .play-btn`): solid primary, wider and flatter while held.
class _PlayButton extends ConsumerWidget {
  const _PlayButton({required this.size, required this.onTap});

  final Size size;
  final VoidCallback onTap;

  static const double _iconSize = 38;
  static const Size _pressedScale = Size(1.05, 0.92);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final radius = BorderRadius.circular(size.height / 2);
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
            borderRadius: radius,
            pressedScale: _pressedScale.height,
            pressedWidthScale: _pressedScale.width,
            // Not an Ink: it would cut off the shadow.
            child: Container(
              height: size.height,
              decoration: BoxDecoration(
                color: colors.primary,
                borderRadius: radius,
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
      style: ButtonStyle(overlayColor: focusOnlyOverlay(context)),
      icon: Icon(
        mode == RepeatMode.one ? AppIcons.repeatOne : AppIcons.repeat,
        color: _modeIconColor(context, isOn: mode != RepeatMode.off),
      ),
    );
  }
}

/// Now playing's shuffle button (user pick 2026-12-10, "Tap goes round"): a tap goes Off →
/// Shuffle → Shuffle by similarity → Off, a long-press opens the Shuffle sheet. Off is a plain
/// icon; on is the same icon in the primary colour; Shuffle by similarity adds a small
/// `auto_awesome` sparkle at the top right, clear of the arrows.
class _ShuffleButton extends StatelessWidget {
  const _ShuffleButton({required this.kind, required this.onTap, required this.onLongPress});

  final ShuffleKind kind;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  /// The sparkle's box in the 48 button (design update 45, `#npShuffle .shf-badge`): 6 from the
  /// top, 7 from the right, 13 big.
  static const double _badgeTop = 6;
  static const double _badgeRight = 7;
  static const double _badgeSize = 13;

  static const double _glyphSize = 24;

  /// Beside the sparkle the arrows are smaller and moved down-left, about 4 clear of it.
  static const double _similarityGlyphSize = 21;
  static const Offset _similarityGlyphShift = Offset(-3, 3);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isOn = kind != ShuffleKind.off;
    final isSimilarity = kind == ShuffleKind.similarity;
    final iconColor = _modeIconColor(context, isOn: isOn);
    return Semantics(
      container: true,
      button: true,
      enabled: true,
      toggled: isOn,
      label: l10n.shuffleButtonTooltip(shuffleKindName(l10n, kind)),
      onTapHint: switch (kind) {
        ShuffleKind.off => l10n.shuffleTapHintTurnOn,
        ShuffleKind.random => l10n.shuffleTapHintNext,
        ShuffleKind.similarity => l10n.shuffleTapHintTurnOff,
      },
      onLongPressHint: l10n.shuffleMoreWays,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          customBorder: const CircleBorder(),
          overlayColor: focusOnlyOverlay(context),
          onTap: onTap,
          onLongPress: onLongPress,
          child: SizedBox.square(
            dimension: AppSizes.iconButton,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // The plain shuffle glyph; the sparkle below has its own place.
                Transform.translate(
                  offset: isSimilarity ? _similarityGlyphShift : Offset.zero,
                  child: ShuffleKindIcon(
                    kind: ShuffleKind.random,
                    color: iconColor,
                    size: isSimilarity ? _similarityGlyphSize : _glyphSize,
                  ),
                ),
                if (isSimilarity)
                  Positioned(
                    right: _badgeRight,
                    top: _badgeTop,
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
