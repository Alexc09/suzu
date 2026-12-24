import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/widgets/song_cover.dart';
import 'inside_motion.dart';
import 'inside_song.dart';
import 'playing_mark.dart';

const _gapWidth = 2.0;
const _ringWidth = 4.0;
const _litRingWidth = 5.0;
const _focusRingWidth = 8.0;

/// The shadow of the dragged cover: this many times as big as the usual one, and this much more
/// opaque.
const _draggedShadow = 1.8;
const _draggedShadowDarker = 0.15;

/// Covers of many songs show at once, so none is decoded bigger than this.
const insideArtworkPx = 256;

/// A round button of the open neighbourhood, for keyboards and screen readers. The finger is
/// handled for all buttons together, by the widget round them.
class RoundButton extends StatefulWidget {
  const RoundButton({
    super.key,
    required this.order,
    required this.label,
    required this.onTap,
    required this.child,
  });

  /// Screen readers go through the buttons in this order.
  final int order;
  final String label;

  /// Null: only words, no button.
  final VoidCallback? onTap;
  final Widget child;

  @override
  State<RoundButton> createState() => _RoundButtonState();
}

class _RoundButtonState extends State<RoundButton> {
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) => FocusableActionDetector(
    enabled: widget.onTap != null,
    onShowFocusHighlight: (value) => setState(() => _isFocused = value),
    actions: {
      ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.onTap?.call()),
    },
    child: Semantics(
      button: widget.onTap != null,
      label: widget.label,
      onTap: widget.onTap,
      sortKey: OrdinalSortKey(widget.order.toDouble()),
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            if (_isFocused) BoxShadow(color: context.colors.primary, spreadRadius: _focusRingWidth),
          ],
        ),
        child: widget.child,
      ),
    ),
  );
}

/// The cover of a song with its ring, and the light and the mark of the song playing.
class RingedCover extends StatelessWidget {
  const RingedCover({
    super.key,
    required this.song,
    required this.diameter,
    required this.colors,
    required this.motion,
    required this.isCurrent,
    required this.isPlaying,
    this.isDragged = false,
  });

  final InsideSong song;
  final double diameter;
  final InsideColors colors;
  final InsideMotion motion;

  /// This is the song playing; [isPlaying] is false while it is paused.
  final bool isCurrent;
  final bool isPlaying;
  final bool isDragged;

  @override
  Widget build(BuildContext context) {
    final surface = context.colors.surface;
    return Stack(
      clipBehavior: Clip.none,
      fit: StackFit.expand,
      children: [
        if (isCurrent)
          RepaintBoundary(
            child: CustomPaint(
              painter: GlowPainter(
                motion: motion,
                color: colors.glow,
                isMoving: isPlaying,
                isDragged: isDragged,
              ),
            ),
          ),
        _Ringed(
          ring: isCurrent ? colors.lit : colors.ring,
          ringWidth: isCurrent ? _litRingWidth : _ringWidth,
          isDragged: isDragged,
          child: _Picture(song: song, diameter: diameter),
        ),
        if (isCurrent)
          Positioned(
            right: -PlayingMarkPainter.past,
            bottom: -PlayingMarkPainter.past,
            width: PlayingMarkPainter.size,
            height: PlayingMarkPainter.size,
            child: RepaintBoundary(
              child: CustomPaint(
                painter: PlayingMarkPainter(
                  motion: motion,
                  colors: colors,
                  edge: surface,
                  isMoving: isPlaying,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Waits for the song's picture by itself, and lets go of it with its button.
class _Picture extends StatelessWidget {
  const _Picture({required this.song, required this.diameter});

  final InsideSong song;
  final double diameter;

  @override
  Widget build(BuildContext context) {
    final artwork = song.artwork;
    if (artwork == null) return _cover(song.cover);
    return Consumer(
      builder: (context, ref, _) => _cover(
        CoverArt(
          seedKey: song.cover.seedKey,
          title: song.cover.title,
          artworkBytes: ref.watch(artwork).value,
        ),
      ),
    );
  }

  Widget _cover(CoverArt art) =>
      SongCover(art: art, size: diameter, radius: diameter / 2, mostDecodedPixels: insideArtworkPx);
}

/// "And N more": a round button with its words under it.
class MoreButton extends StatelessWidget {
  const MoreButton({
    super.key,
    required this.words,
    required this.colors,
    required this.diameter,
    this.isDragged = false,
  });

  final String words;
  final InsideColors colors;
  final double diameter;
  final bool isDragged;

  static const _above = 7.0;
  static const _padding = EdgeInsets.symmetric(horizontal: 8, vertical: 2);
  static const _radius = 8.0;
  static const _iconSize = 22.0;

  static TextStyle _style(BuildContext context) =>
      Theme.of(context).textTheme.labelMedium!.copyWith(fontWeight: FontWeight.w600);

  /// The room [words] take under the button.
  static Size labelSize(BuildContext context, String words) {
    final painter = TextPainter(
      text: TextSpan(text: words, style: _style(context)),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final size = painter.size;
    painter.dispose();
    return Size(size.width + _padding.horizontal, _above + size.height + _padding.vertical);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final label = labelSize(context, words);
    return Stack(
      clipBehavior: Clip.none,
      fit: StackFit.expand,
      children: [
        _Ringed(
          ring: colors.ring,
          ringWidth: _ringWidth,
          isDragged: isDragged,
          child: DecoratedBox(
            decoration: BoxDecoration(shape: BoxShape.circle, color: scheme.surface),
            child: Icon(AppIcons.moreHoriz, size: _iconSize, color: scheme.onSurface),
          ),
        ),
        Positioned(
          top: diameter + _above,
          left: (diameter - label.width) / 2,
          width: label.width,
          height: label.height - _above,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(_radius),
              boxShadow: context.appColors.shadows,
            ),
            child: Center(
              child: Text(
                words,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.visible,
                style: _style(context).copyWith(color: scheme.onSurface),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Ringed extends StatelessWidget {
  const _Ringed({
    required this.ring,
    required this.ringWidth,
    required this.isDragged,
    required this.child,
  });

  final Color ring;
  final double ringWidth;
  final bool isDragged;
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      boxShadow: [
        for (final shadow in context.appColors.shadows) isDragged ? _deeper(shadow) : shadow,
        BoxShadow(color: ring, spreadRadius: ringWidth),
        BoxShadow(color: context.colors.surface, spreadRadius: _gapWidth),
      ],
    ),
    child: child,
  );

  static BoxShadow _deeper(BoxShadow shadow) => shadow
      .scale(_draggedShadow)
      .copyWith(
        color: shadow.color.withValues(alpha: (shadow.color.a + _draggedShadowDarker).clamp(0, 1)),
      );
}
