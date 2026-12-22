import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';

import '../cover_flight/cover_place.dart';
import '../format/artist_name.dart';
import '../glass/glass.dart';
import '../l10n/app_localizations.dart';
import '../speed_pitch/speed_badge.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_icons.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import 'song_cover.dart';

/// What the mini player shows. A plain value: the now-playing feature builds it from the player.
@immutable
class MiniPlayerViewState {
  const MiniPlayerViewState({
    required this.songKey,
    required this.title,
    required this.artist,
    required this.isPlaying,
    this.artworkBytes,
  });

  /// Stable per song (its id); picks the default cover's colour.
  final String songKey;
  final String title;

  /// Null or empty shows "Unknown artist".
  final String? artist;

  /// Embedded or album art, or null for the default cover (spec §6.20).
  final Uint8List? artworkBytes;
  final bool isPlaying;

  @override
  bool operator ==(Object other) =>
      other is MiniPlayerViewState &&
      other.songKey == songKey &&
      other.title == title &&
      other.artist == artist &&
      identical(other.artworkBytes, artworkBytes) &&
      other.isPlaying == isPlaying;

  @override
  int get hashCode => Object.hash(songKey, title, artist, artworkBytes, isPlaying);
}

/// The mini player above the bottom bar: a capsule of glass with a round cover, the title, the
/// artist and play/pause. The part already played is light inside the glass. A tap opens Now
/// playing; a sideways swipe moves the song out of the capsule and skips (spec §6.12).
class MiniPlayer extends StatefulWidget {
  const MiniPlayer({
    super.key,
    required this.state,
    required this.progress,
    required this.onOpen,
    required this.onPlayPause,
    required this.onSkipNext,
    required this.onSkipPrevious,
    this.speedBadge,
    this.onSpeedBadgeTap,
    this.coverPlace,
  });

  final MiniPlayerViewState state;

  /// How far through the song, 0–1. On its own, because it changes twice a second while music
  /// plays: only the light follows it, and nothing here is built again.
  final ValueListenable<double> progress;
  final VoidCallback onOpen;
  final VoidCallback onPlayPause;
  final VoidCallback onSkipNext;
  final VoidCallback onSkipPrevious;

  /// The changed speed and pitch ("1.25× · +2 st"), shown before the artist; null hides it.
  final String? speedBadge;

  /// Opens Speed and pitch (spec §2 "Speed badge").
  final VoidCallback? onSpeedBadgeTap;

  /// Where Now playing's cover flies from and to; null keeps the cover here at all times.
  final CoverPlace? coverPlace;

  /// How much wider and flatter the capsule is while pressed.
  static const Size pressedScale = Size(1.02, 0.93);

  @override
  State<MiniPlayer> createState() => _MiniPlayerState();
}

class _MiniPlayerState extends State<MiniPlayer> with TickerProviderStateMixin {
  static const double _coverSize = 48;
  static const double _sidePadding = 8;
  static const double _coverGap = 12;
  static const double _playIconSize = 30;

  static const Duration _pressDown = Duration(milliseconds: 110);
  static const _pressRelease = AppSpring(
    stiffness: 420,
    dampingRatio: 0.42,
    settleDuration: Duration(milliseconds: 700),
  );

  static const Duration _skipOut = Duration(milliseconds: 150);
  static const Curve _skipOutCurve = Cubic(0.3, 0, 1, 1);

  /// The next song comes in from this share of the width, on the other side.
  static const double _skipInFrom = 0.45;

  /// A dragged song fades to [_dragFade] less over this many dp.
  static const double _dragFadeDistance = 260;
  static const double _dragFade = 0.7;

  /// 0 at rest, 1 pressed; the spring goes past 0 on the way back.
  late final AnimationController _press = AnimationController.unbounded(vsync: this, value: 0);

  /// How far the song is from its place, in dp.
  late final AnimationController _songOffset = AnimationController.unbounded(vsync: this, value: 0);
  double _dragDistance = 0;
  bool _isDragging = false;

  @override
  void dispose() {
    _press.dispose();
    _songOffset.dispose();
    super.dispose();
  }

  void _onPressDown() {
    if (AppMotion.isReduced(context)) return;
    _press.animateTo(1, duration: _pressDown, curve: Curves.easeOut);
  }

  void _onPressEnd() {
    // A quick tap ends before the squash has moved: its value is still 0, but it is on its way.
    if (_press.value == 0 && !_press.isAnimating) return;
    _press.animateWith(SpringSimulation(_pressRelease.description, _press.value, 0, 0));
  }

  void _onDragUpdate(DragUpdateDetails details) {
    _dragDistance += details.primaryDelta ?? 0;
    _isDragging = _isDragging || _dragDistance.abs() > AppGestures.miniPlayerSwipeStart;
    if (_isDragging) _songOffset.value = _dragDistance;
  }

  void _onDragEnd(double velocity, double width) {
    final isFarEnough = _dragDistance.abs() > width * AppGestures.miniPlayerSkipFraction;
    final isFlick = velocity.abs() > AppGestures.miniPlayerSkipVelocity;
    final isSkip = _isDragging && (isFarEnough || isFlick);
    final isLeft = (isFarEnough ? _dragDistance : velocity) < 0;
    _dragDistance = 0;
    _isDragging = false;
    if (!isSkip) return _songBack();
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    // Swipe left = next, right = previous (mirrored in right-to-left layouts).
    final skip = isLeft != isRtl ? widget.onSkipNext : widget.onSkipPrevious;
    if (AppMotion.isReduced(context)) {
      _songOffset.value = 0;
      return skip();
    }
    final out = isLeft ? -width : width;
    // Also when the mini player goes away meanwhile: the swipe was done.
    _songOffset.animateTo(out, duration: _skipOut, curve: _skipOutCurve).whenCompleteOrCancel(() {
      skip();
      if (!mounted || _isDragging) return;
      _songOffset.value = -out * _skipInFrom;
      _songBack();
    });
  }

  void _onDragCancel() {
    _dragDistance = 0;
    _isDragging = false;
    _songBack();
  }

  void _songBack() {
    if (_songOffset.value == 0) return;
    if (AppMotion.isReduced(context)) {
      _songOffset.value = 0;
    } else {
      _songOffset.animateTo(
        0,
        duration: AppMotion.standard.settleDuration,
        curve: AppMotion.standard.curve,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = widget.state;
    return LayoutBuilder(
      builder: (context, constraints) => Semantics(
        customSemanticsActions: {
          CustomSemanticsAction(label: l10n.next): widget.onSkipNext,
          CustomSemanticsAction(label: l10n.previous): widget.onSkipPrevious,
        },
        child: GestureDetector(
          onHorizontalDragUpdate: _onDragUpdate,
          onHorizontalDragEnd: (details) =>
              _onDragEnd(details.primaryVelocity ?? 0, constraints.maxWidth),
          onHorizontalDragCancel: _onDragCancel,
          child: AnimatedBuilder(
            animation: _press,
            builder: (context, child) => Transform.scale(
              scaleX: 1 + (MiniPlayer.pressedScale.width - 1) * _press.value,
              scaleY: 1 + (MiniPlayer.pressedScale.height - 1) * _press.value,
              child: child,
            ),
            child: GlassPane(
              kind: GlassKind.miniPlayer,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(GlassKind.miniPlayer.radius),
                child: Stack(
                  children: [
                    Positioned.fill(child: MiniPlayerGlow(progress: widget.progress)),
                    _openArea(context, l10n),
                    PositionedDirectional(
                      end: _sidePadding,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: IconButton(
                          onPressed: widget.onPlayPause,
                          tooltip: state.isPlaying ? l10n.pause : l10n.play,
                          icon: Icon(
                            state.isPlaying ? AppIcons.pause : AppIcons.playArrow,
                            size: _playIconSize,
                            fill: 1,
                            color: context.colors.onSurface,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _openArea(BuildContext context, AppLocalizations l10n) => Semantics(
    label: l10n.miniPlayerOpen,
    child: InkWell(
      onTap: widget.onOpen,
      onTapDown: (_) => _onPressDown(),
      onTapUp: (_) => _onPressEnd(),
      onTapCancel: _onPressEnd,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.miniPlayerHeight),
        child: Padding(
          padding: const EdgeInsetsDirectional.only(
            start: _sidePadding,
            end: _sidePadding + AppSizes.iconButton + AppSpacing.xs,
          ),
          child: AnimatedBuilder(
            animation: _songOffset,
            builder: (context, child) => Transform.translate(
              offset: Offset(_songOffset.value, 0),
              child: Opacity(
                opacity: 1 - math.min(1, _songOffset.value.abs() / _dragFadeDistance) * _dragFade,
                child: child,
              ),
            ),
            child: _song(context, l10n),
          ),
        ),
      ),
    ),
  );

  Widget _song(BuildContext context, AppLocalizations l10n) {
    final state = widget.state;
    final text = context.appText;
    final onGlass = context.colors.onSurface;
    final art = CoverArt(
      seedKey: state.songKey,
      title: state.title,
      artworkBytes: state.artworkBytes,
    );
    final cover = SongCover(art: art, size: _coverSize, radius: _coverSize / 2);
    final place = widget.coverPlace;
    return Row(
      children: [
        if (place == null)
          cover
        else
          CoverPlaceBox(place: place, radius: _coverSize / 2, art: art, child: cover),
        const SizedBox(width: _coverGap),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                state.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.miniPlayerTitle.copyWith(color: onGlass),
              ),
              _ArtistLine(
                artist: shownArtist(state.artist, l10n.unknownArtist),
                // Not the muted colour: grey can't stay readable over moving covers.
                style: text.miniPlayerArtist.copyWith(color: onGlass),
                speedBadge: widget.speedBadge,
                onSpeedBadgeTap: widget.onSpeedBadgeTap,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The artist, after the small speed badge when speed or pitch is not normal.
class _ArtistLine extends StatelessWidget {
  const _ArtistLine({
    required this.artist,
    required this.style,
    required this.speedBadge,
    required this.onSpeedBadgeTap,
  });

  final String artist;
  final TextStyle style;
  final String? speedBadge;
  final VoidCallback? onSpeedBadgeTap;

  @override
  Widget build(BuildContext context) {
    final artistText = Text(artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: style);
    final badge = speedBadge;
    final onTap = onSpeedBadgeTap;
    if (badge == null || onTap == null) return artistText;
    return Row(
      children: [
        SpeedBadge(text: badge, onTap: onTap, size: SpeedBadgeSize.small),
        // Design `.sp-badge.sm { margin-right: 6px }`.
        const SizedBox(width: 6),
        Flexible(child: artistText),
      ],
    );
  }
}

/// The part already played, as light inside the glass: brightest along the bottom edge, with a
/// soft end. It is at least as wide as the capsule's round end, or it would not show.
///
/// It asks for a new frame only when its end moves by a pixel of the screen.
class MiniPlayerGlow extends LeafRenderObjectWidget {
  const MiniPlayerGlow({super.key, required this.progress});

  /// How far through the song, 0–1.
  final ValueListenable<double> progress;

  @override
  RenderMiniPlayerGlow createRenderObject(BuildContext context) => RenderMiniPlayerGlow._(
    _GlowLook(
      progress: progress,
      color: context.colors.primary,
      isRtl: Directionality.of(context) == TextDirection.rtl,
      pixelRatio: MediaQuery.devicePixelRatioOf(context),
    ),
  );

  @override
  void updateRenderObject(BuildContext context, RenderMiniPlayerGlow renderObject) =>
      renderObject._update(
        _GlowLook(
          progress: progress,
          color: context.colors.primary,
          isRtl: Directionality.of(context) == TextDirection.rtl,
          pixelRatio: MediaQuery.devicePixelRatioOf(context),
        ),
      );
}

@immutable
class _GlowLook {
  const _GlowLook({
    required this.progress,
    required this.color,
    required this.isRtl,
    required this.pixelRatio,
  });

  final ValueListenable<double> progress;
  final Color color;
  final bool isRtl;
  final double pixelRatio;

  @override
  bool operator ==(Object other) =>
      other is _GlowLook &&
      other.progress == progress &&
      other.color == color &&
      other.isRtl == isRtl &&
      other.pixelRatio == pixelRatio;

  @override
  int get hashCode => Object.hash(progress, color, isRtl, pixelRatio);
}

class RenderMiniPlayerGlow extends RenderBox {
  RenderMiniPlayerGlow._(this._look);

  _GlowLook _look;

  /// The screen pixel where the light ended when it was last painted.
  int? _paintedEnd;

  static const double _minWidth = 32;
  static const double _endFade = 18;
  static const double _lineHeight = 2;
  static const double _lineOpacity = 0.8;

  // From the bottom up.
  static const List<double> _opacities = [0.46, 0.2, 0.1];
  static const List<double> _stops = [0, 0.34, 1];

  void _update(_GlowLook look) {
    if (look == _look) return;
    if (attached) _look.progress.removeListener(_onProgress);
    _look = look;
    if (attached) _look.progress.addListener(_onProgress);
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _look.progress.addListener(_onProgress);
  }

  @override
  void detach() {
    _look.progress.removeListener(_onProgress);
    super.detach();
  }

  void _onProgress() {
    if (_end != _paintedEnd) markNeedsPaint();
  }

  double get _width => math.max(_minWidth, size.width * _look.progress.value.clamp(0.0, 1.0));

  int get _end => (_width * _look.pixelRatio).round();

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void paint(PaintingContext context, Offset offset) {
    final width = _width;
    _paintedEnd = _end;
    final color = _look.color;
    final canvas = context.canvas
      ..save()
      ..translate(offset.dx, offset.dy);
    if (_look.isRtl) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    final box = Offset.zero & Size(width, size.height);
    canvas.saveLayer(box, Paint());
    canvas.drawRect(
      box,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [for (final opacity in _opacities) color.withValues(alpha: opacity)],
          stops: _stops,
        ).createShader(box),
    );
    canvas.drawRect(
      Rect.fromLTRB(0, size.height - _lineHeight, width, size.height),
      Paint()..color = color.withValues(alpha: _lineOpacity),
    );
    final end = Rect.fromLTRB(width - _endFade, 0, width, size.height);
    canvas
      ..drawRect(
        end,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = const LinearGradient(
            colors: [Color(0xFF000000), Color(0x00000000)],
          ).createShader(end),
      )
      ..restore()
      ..restore();
  }
}
