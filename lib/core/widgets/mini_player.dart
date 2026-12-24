import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';

import '../cover_flight/cover_place.dart';
import '../glass/glass.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_icons.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import 'keeps_its_room.dart';
import 'mini_player_song.dart';
import 'song_cover.dart';

export 'mini_player_song.dart' show MiniPlayerSong;

/// What the mini player shows. A plain value: the now-playing feature builds it from the player.
@immutable
class MiniPlayerViewState {
  const MiniPlayerViewState({
    required this.cover,
    required this.title,
    required this.artist,
    required this.isPlaying,
    this.next,
    this.previous,
    this.hasNext = true,
    this.startsAgainOnPrevious = false,
  });

  /// May still be that of the song before, until this song's own is loaded.
  final CoverArt cover;
  final String title;

  /// Null or empty shows "Unknown artist".
  final String? artist;

  final bool isPlaying;

  /// The songs after and before this one in the queue. Null when there is none, or while its title
  /// is still being read.
  final MiniPlayerSong? next;
  final MiniPlayerSong? previous;

  /// False at the end of the queue: a swipe to the next song goes nowhere.
  final bool hasNext;

  /// Going back starts this song again instead of the one before: it is some seconds in, or first.
  final bool startsAgainOnPrevious;

  MiniPlayerSong get song => MiniPlayerSong(cover: cover, title: title, artist: artist);

  @override
  bool operator ==(Object other) =>
      other is MiniPlayerViewState &&
      other.cover == cover &&
      other.title == title &&
      other.artist == artist &&
      other.isPlaying == isPlaying &&
      other.next == next &&
      other.previous == previous &&
      other.hasNext == hasNext &&
      other.startsAgainOnPrevious == startsAgainOnPrevious;

  @override
  int get hashCode =>
      Object.hash(cover, title, artist, isPlaying, next, previous, hasNext, startsAgainOnPrevious);
}

/// The mini player above the bottom bar: a capsule of glass with a round cover, the title, the
/// artist and play/pause. The part already played is light inside the glass. A tap opens Now
/// playing; a sideways swipe moves the song out of the capsule and the next or previous one in, and
/// skips (spec §6.12).
class MiniPlayer extends StatefulWidget {
  const MiniPlayer({
    super.key,
    required this.state,
    required this.progress,
    required this.onOpen,
    required this.onPlayPause,
    required this.onSkipNext,
    required this.onSkipPrevious,
    this.onSwipeToPrevious,
    this.onStartAgain,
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

  /// A swipe does what it showed, also when the song has played a little further meanwhile: it goes
  /// to [MiniPlayerViewState.previous], or starts the song again. Null uses [onSkipPrevious].
  final VoidCallback? onSwipeToPrevious;
  final VoidCallback? onStartAgain;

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

/// Where a song stands in the mini player's row of three, while no finger moves it.
enum _Place { left, middle, right }

/// After a swipe: [target] stays in the capsule until the player has moved on from [from].
@immutable
class _Arrival {
  const _Arrival({required this.from, required this.target});

  final MiniPlayerSong from;

  /// Null when the swipe was faster than the reading of its title: then nothing shows meanwhile.
  final MiniPlayerSong? target;

  bool isOver(MiniPlayerSong playing) {
    final target = this.target;
    if (target == null) return playing != from;
    if (playing.isSameSong(target)) return true;
    // The right title with the old cover: its own is on the way.
    return !playing.hasSameWords(target) && !playing.hasSameWords(from);
  }
}

class _MiniPlayerState extends State<MiniPlayer> with TickerProviderStateMixin {
  static const double _sidePadding = 8;
  static const double _playIconSize = 30;

  static const Duration _pressDown = Duration(milliseconds: 110);
  static const _pressRelease = AppSpring(
    stiffness: 420,
    dampingRatio: 0.42,
    settleDuration: Duration(milliseconds: 700),
  );

  static const Duration _skipOut = Duration(milliseconds: 150);
  static const Curve _skipOutCurve = Cubic(0.3, 0, 1, 1);

  /// At the end of the queue the song follows the finger only by this share.
  static const double _endResistance = 0.3;

  /// The player answers a skip well within this time. If it does not, the playing song shows again.
  static const Duration _arrivalTimeout = Duration(seconds: 1);

  /// 0 at rest, 1 pressed; the spring goes past 0 on the way back.
  late final AnimationController _press = AnimationController.unbounded(vsync: this, value: 0);

  /// How far the song is from its place, in dp.
  late final AnimationController _songOffset = AnimationController.unbounded(vsync: this, value: 0);

  /// How far the song was dragged since the swipe began. The finger went a little further: Flutter
  /// leaves out the move that only starts the drag.
  double _dragDistance = 0;
  bool _isDragging = false;
  double _fingerDownX = 0;

  /// [MiniPlayerViewState.startsAgainOnPrevious] when the swipe began, so that the song that comes
  /// in does not change under the finger while the music plays on.
  bool _swipeStartsAgain = false;

  _Arrival? _arrival;
  Timer? _arrivalTimer;

  bool get _isRtl => Directionality.of(context) == TextDirection.rtl;

  bool get _startsAgainOnPrevious => _isDragging || _songOffset.value != 0
      ? _swipeStartsAgain
      : widget.state.startsAgainOnPrevious;

  /// False from a swipe until the player is on its song: [widget.state] is still of the song before.
  bool get _areNeighboursKnown {
    final arrival = _arrival;
    if (arrival == null) return true;
    return arrival.target?.hasSameWords(widget.state.song) ?? false;
  }

  bool get _hasNext => !_areNeighboursKnown || widget.state.hasNext;

  MiniPlayerSong? _neighbour({required bool isNext, required bool startsAgain}) {
    if (!_areNeighboursKnown) return null;
    final state = widget.state;
    if (isNext) return state.next;
    return startsAgain ? state.song : state.previous;
  }

  @override
  void didUpdateWidget(MiniPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_arrival?.isOver(widget.state.song) ?? false) _endArrival();
  }

  @override
  void dispose() {
    _arrivalTimer?.cancel();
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

  /// Swipe left = next, right = previous (mirrored in right-to-left layouts).
  bool _isTowardsNext(double distance) => (distance < 0) != _isRtl;

  void _onDragUpdate(DragUpdateDetails details) {
    _dragDistance += details.primaryDelta ?? 0;
    if (!_isDragging) {
      if (_dragDistance.abs() <= AppGestures.miniPlayerSwipeStart) return;
      _isDragging = true;
      _swipeStartsAgain = widget.state.startsAgainOnPrevious;
    }
    final isAtEnd = _isTowardsNext(_dragDistance) && !_hasNext;
    _songOffset.value = isAtEnd ? _dragDistance * _endResistance : _dragDistance;
  }

  void _onDragEnd(DragEndDetails details, {required double width, required double pageWidth}) {
    final velocity = details.primaryVelocity ?? 0;
    // Android can report a very quick swipe as one or two moves, with most of its way in the first.
    final fingerDistance = details.localPosition.dx - _fingerDownX;
    if (!_isDragging) _swipeStartsAgain = widget.state.startsAgainOnPrevious;
    final isFarEnough = fingerDistance.abs() > width * AppGestures.miniPlayerSkipFraction;
    final isFlick = velocity.abs() > AppGestures.miniPlayerSkipVelocity;
    final isSkip = isFarEnough || isFlick;
    final direction = isFarEnough ? fingerDistance : velocity;
    _dragDistance = 0;
    _isDragging = false;
    final isNext = _isTowardsNext(direction);
    if (!isSkip || isNext && !_hasNext) return _songBack();
    final startsAgain = _swipeStartsAgain;
    if (AppMotion.isReduced(context)) return _skip(isNext: isNext, startsAgain: startsAgain);
    _songOffset
        .animateTo(direction.sign * pageWidth, duration: _skipOut, curve: _skipOutCurve)
        // Also when the mini player goes away meanwhile: the swipe was done.
        .whenCompleteOrCancel(() => _skip(isNext: isNext, startsAgain: startsAgain));
  }

  /// The swiped-to song takes the place of the one before, and the player follows.
  void _skip({required bool isNext, required bool startsAgain}) {
    if (mounted) {
      final arrival = _Arrival(
        from: widget.state.song,
        target: _neighbour(isNext: isNext, startsAgain: startsAgain),
      );
      if (!_isDragging) _songOffset.value = 0;
      _endArrival();
      if (!arrival.isOver(widget.state.song)) {
        _arrival = arrival;
        _arrivalTimer = Timer(_arrivalTimeout, _onArrivalTimeout);
      }
      setState(() {});
    }
    if (isNext) {
      widget.onSkipNext();
    } else {
      final swipe = startsAgain ? widget.onStartAgain : widget.onSwipeToPrevious;
      (swipe ?? widget.onSkipPrevious)();
    }
  }

  void _onArrivalTimeout() {
    // On the right song, and only its cover is slow: the old cover must not come back for it.
    if (_areNeighboursKnown) return;
    setState(_endArrival);
  }

  void _endArrival() {
    _arrivalTimer?.cancel();
    _arrival = null;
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
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final pageWidth = width - _playButtonRoom;
        return Semantics(
          customSemanticsActions: {
            CustomSemanticsAction(label: l10n.next): widget.onSkipNext,
            CustomSemanticsAction(label: l10n.previous): widget.onSkipPrevious,
          },
          child: GestureDetector(
            onHorizontalDragDown: (details) => _fingerDownX = details.localPosition.dx,
            onHorizontalDragUpdate: _onDragUpdate,
            onHorizontalDragEnd: (details) =>
                _onDragEnd(details, width: width, pageWidth: pageWidth),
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
                      _openArea(l10n, pageWidth),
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
        );
      },
    );
  }

  static const double _playButtonRoom = _sidePadding + AppSizes.iconButton + AppSpacing.xs;

  Widget _openArea(AppLocalizations l10n, double pageWidth) => Semantics(
    label: l10n.miniPlayerOpen,
    child: InkWell(
      onTap: widget.onOpen,
      onTapDown: (_) => _onPressDown(),
      onTapUp: (_) => _onPressEnd(),
      onTapCancel: _onPressEnd,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.miniPlayerHeight),
        child: Padding(
          padding: const EdgeInsetsDirectional.only(end: _playButtonRoom),
          // On its own, so that a swipe does not paint the glass and its light again.
          child: RepaintBoundary(
            child: ClipRect(
              child: Stack(
                fit: StackFit.passthrough,
                children: [for (final place in _Place.values) _songAt(place, pageWidth)],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  /// The playing song in the middle, or the one before or after it at its side. Those are built and
  /// their covers decoded when the song changes, not when a swipe begins.
  Widget _songAt(_Place place, double pageWidth) {
    final isMiddle = place == _Place.middle;
    final arrival = _arrival;
    final song = isMiddle
        ? (arrival == null ? widget.state.song : arrival.target)
        : _neighbour(
            isNext: (place == _Place.right) != _isRtl,
            startsAgain: _startsAgainOnPrevious,
          );
    Widget page = RepaintBoundary(
      child: Padding(
        padding: const EdgeInsetsDirectional.only(start: _sidePadding),
        child: song == null && !isMiddle
            ? null
            : MiniPlayerSongRow(
                song: song ?? widget.state.song,
                speedBadge: widget.speedBadge,
                onSpeedBadgeTap: widget.onSpeedBadgeTap,
                coverPlace: isMiddle ? widget.coverPlace : null,
              ),
      ),
    );
    if (isMiddle) {
      page = KeepsItsRoom(isVisible: song != null, child: page);
    } else {
      page = ExcludeSemantics(child: IgnorePointer(child: page));
    }
    final side = place.index - _Place.middle.index;
    final moving = AnimatedBuilder(
      animation: _songOffset,
      builder: (context, page) {
        final offset = _songOffset.value;
        return Offstage(
          offstage: !isMiddle && offset * side >= 0,
          child: Transform.translate(offset: Offset(offset + side * pageWidth, 0), child: page),
        );
      },
      child: page,
    );
    return isMiddle ? moving : Positioned.fill(child: moving);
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
