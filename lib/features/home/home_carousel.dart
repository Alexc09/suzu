import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_motion.dart';
import 'home_state.dart';
import 'recent_row_card.dart';
import 'recent_row_geometry.dart';
import 'recent_row_motion.dart';

/// "Recently played" (design "Glide", tonal-recent): a large, a medium and a small card that grow
/// and shrink as they travel. The row follows the finger 1:1; after the release one spring takes
/// it to a card. A tap on a card brings it to the front and plays it, with the row as the queue.
/// With Android's "Remove animations" it is a plain row that slides.
class HomeCarousel extends StatefulWidget {
  const HomeCarousel({super.key, required this.songs, required this.onPlay});

  final List<HomeSong> songs;
  final void Function(int index) onPlay;

  static const double height = 220;

  /// Landscape (the design has none for Home): lower, so the whole row shows above the mini
  /// player (review R1-D08).
  static const double landscapeHeight = 160;

  @override
  State<HomeCarousel> createState() => _HomeCarouselState();
}

class _HomeCarouselState extends State<HomeCarousel> with SingleTickerProviderStateMixin {
  /// The finger travel shown now.
  late final AnimationController _travel = AnimationController.unbounded(vsync: this);

  late RecentRowGeometry _geometry;
  double _viewWidth = 0;

  /// The card the spring is taking the row to, or the one it rests on.
  int _goal = 0;

  // The finger on the row.
  int? _pointer;
  int _cardAtPress = 0;
  bool _wasCaught = false;
  bool _isDragging = false;
  double _rawTravel = 0;
  Duration _lastEventTime = Duration.zero;
  RecentRowSpeed _speed = RecentRowSpeed();

  @override
  void dispose() {
    _travel.dispose();
    super.dispose();
  }

  /// New sizes (rotation, another number of songs): the row stays on its card.
  void _updateGeometry(double viewWidth, {required bool isPlain}) {
    final rowWidth = viewWidth - 2 * RecentRowGeometry.sideMargin;
    final isFirst = _viewWidth == 0;
    if (!isFirst &&
        _geometry.rowWidth == rowWidth &&
        _geometry.cardCount == widget.songs.length &&
        _geometry.isPlain == isPlain) {
      return;
    }
    _viewWidth = viewWidth;
    _geometry = RecentRowGeometry(
      rowWidth: rowWidth,
      cardCount: widget.songs.length,
      isPlain: isPlain,
    );
    _goal = _goal.clamp(0, widget.songs.length - 1);
    if (!isFirst) _travel.value = _geometry.stops[_goal];
  }

  void _settle(int card, {double speed = 0}) {
    _goal = card.clamp(0, widget.songs.length - 1);
    final target = _geometry.stops[_goal];
    final distance = _travel.value - target;
    if (distance == 0 && speed == 0) return;
    _travel
        .animateWith(
          SpringSimulation(
            RecentRowMotion.spring,
            _travel.value,
            target,
            RecentRowMotion.startVelocity(speed, distance),
            tolerance: RecentRowMotion.springTolerance,
            snapToEnd: true,
          ),
        )
        .ignore();
  }

  void _pressed(PointerDownEvent event) {
    if (_pointer != null) return;
    _pointer = event.pointer;
    _wasCaught =
        _travel.isAnimating &&
        (_geometry.stops[_goal] - _travel.value).abs() > RecentRowMotion.movingDistance;
    _cardAtPress = _goal;
    _travel.stop();
  }

  void _released(PointerEvent event) {
    if (event.pointer != _pointer) return;
    _pointer = null;
    // A drag settles in _dragEnded, with the finger's speed.
    if (!_isDragging) _settle(_cardAtPress);
  }

  void _dragStarted(DragStartDetails details) {
    _speed = RecentRowSpeed();
    _rawTravel = RecentRowMotion.ungive(_travel.value, _geometry.end, _viewWidth);
  }

  void _dragged(DragUpdateDetails details) {
    _isDragging = true;
    _rawTravel -= details.delta.dx;
    _travel.value = RecentRowMotion.give(_rawTravel, _geometry.end, _viewWidth);
    _speed.add(details.sourceTimeStamp ?? _lastEventTime, _travel.value);
  }

  void _dragEnded() {
    if (!_isDragging) return;
    _isDragging = false;
    final speed = _speed.at(_lastEventTime);
    final card = RecentRowMotion.cardAfterRelease(
      geometry: _geometry,
      travel: _travel.value,
      speed: speed,
      from: _cardAtPress,
    );
    _settle(card, speed: speed);
  }

  void _tapped(int index) {
    if (_wasCaught) {
      // The touch stopped the moving row: not a tap.
      _wasCaught = false;
      return;
    }
    _settle(index);
    widget.onPlay(index);
  }

  @override
  Widget build(BuildContext context) {
    final isLandscape = MediaQuery.orientationOf(context) == Orientation.landscape;
    final height = isLandscape ? HomeCarousel.landscapeHeight : HomeCarousel.height;
    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          _updateGeometry(constraints.maxWidth, isPlain: AppMotion.isReduced(context));
          return Listener(
            onPointerDown: _pressed,
            onPointerMove: (event) => _lastEventTime = event.timeStamp,
            onPointerUp: (event) {
              _lastEventTime = event.timeStamp;
              _released(event);
            },
            onPointerCancel: _released,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: _dragStarted,
              onHorizontalDragUpdate: _dragged,
              onHorizontalDragEnd: (_) => _dragEnded(),
              onHorizontalDragCancel: _dragEnded,
              excludeFromSemantics: true,
              child: AnimatedBuilder(
                animation: _travel,
                builder: (context, _) => _buildRow(context, height),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildRow(BuildContext context, double height) {
    final travel = _travel.value;
    final p = _geometry.cardsAt(travel);
    final front = p.round();
    final overshoot = travel < 0
        ? -travel
        : travel > _geometry.end
        ? _geometry.end - travel
        : 0.0;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: AppLocalizations.of(context).homeRecentlyPlayed,
      onScrollLeft: front < widget.songs.length - 1 ? () => _settle(_goal + 1) : null,
      onScrollRight: front > 0 ? () => _settle(_goal - 1) : null,
      child: ClipRect(
        child: Stack(
          children: [
            for (var i = 0; i < widget.songs.length; i++)
              Positioned(
                key: ValueKey(widget.songs[i].id),
                left: 0,
                top: 0,
                width: _geometry.largeWidth,
                height: height,
                child: _buildCard(context, index: i, p: p, overshoot: overshoot, height: height),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard(
    BuildContext context, {
    required int index,
    required double p,
    required double overshoot,
    required double height,
  }) {
    final song = widget.songs[index];
    final box = _geometry.boxAt(p, index);
    final left = RecentRowGeometry.sideMargin + box.left + overshoot;
    final isSeen = left + box.width > 0 && left < _viewWidth;
    final cut = (_geometry.largeWidth - box.width) / 2;
    return Transform.translate(
      offset: Offset(left - cut, 0),
      // A card out of view keeps its decoded cover, so it never slides in empty.
      child: Offstage(
        offstage: !isSeen,
        child: ClipRRect(
          clipper: _CardClipper(cut: cut),
          child: Stack(
            fit: StackFit.expand,
            children: [
              ExcludeSemantics(
                child: RecentRowCard(
                  song: song,
                  width: _geometry.largeWidth,
                  height: height,
                  look: _lookOf(index, p, cut),
                ),
              ),
              Semantics(
                button: true,
                label: AppLocalizations.of(context).homePlaySong(song.title),
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    onTap: () => _tapped(index),
                    onFocusChange: (hasFocus) {
                      if (hasFocus) _settle(index);
                    },
                    splashFactory: NoSplash.splashFactory,
                    highlightColor: Colors.transparent,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The cover lags this far per card.
  static const double _coverLag = 20;
  static const double _wordsFrom = 0.58;
  static const double _wordsOver = 0.3;

  RecentCardLook _lookOf(int index, double p, double cut) {
    if (_geometry.isPlain) {
      return const RecentCardLook(cut: 0, scale: 1, coverShift: 0, wordsOpacity: 1);
    }
    final scale = 1 - 2 * cut / _geometry.largeWidth;
    return RecentCardLook(
      cut: cut,
      scale: scale,
      coverShift: (p - index).clamp(-2.0, 2.0) * _coverLag,
      wordsOpacity: _smoothstep((scale - _wordsFrom) / _wordsOver),
    );
  }

  static double _smoothstep(double value) {
    final t = value.clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }
}

/// Cuts [cut] off both sides of a card and rounds the corners.
class _CardClipper extends CustomClipper<RRect> {
  const _CardClipper({required this.cut});

  final double cut;

  @override
  RRect getClip(Size size) => RRect.fromLTRBR(
    cut,
    0,
    size.width - cut,
    size.height,
    const Radius.circular(AppRadii.large),
  ).scaleRadii();

  @override
  bool shouldReclip(_CardClipper oldClipper) => oldClipper.cut != cut;
}
