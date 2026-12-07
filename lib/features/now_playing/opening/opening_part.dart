import 'package:flutter/widgets.dart';

import '../../../core/cover_flight/cover_place.dart';
import 'cover_flight.dart';
import 'opening_motion.dart';
import 'page_drag.dart';

/// Gives Now playing's parts the motion of the route they are on.
class NowPlayingOpening extends InheritedWidget {
  const NowPlayingOpening({
    super.key,
    required this.motion,
    required this.flight,
    required this.drag,
    required super.child,
  });

  final OpeningMotion motion;
  final CoverFlight flight;
  final PageDrag drag;

  /// Null when the page is not on its own route.
  static NowPlayingOpening? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<NowPlayingOpening>();

  @override
  bool updateShouldNotify(NowPlayingOpening oldWidget) => motion != oldWidget.motion;
}

/// A part that comes in after the ones before it: it fades in and moves up (design
/// `.np-content > *`).
class OpeningPart extends StatelessWidget {
  const OpeningPart({super.key, required this.index, this.fades = true, required this.child});

  /// The design's `--i`.
  static const int head = 0;
  static const int title = 2;
  static const int seekBar = 3;
  static const int controls = 4;
  static const int pills = 5;
  static const int quickActions = 6;

  final int index;

  /// False for glass, which only moves.
  final bool fades;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final motion = NowPlayingOpening.maybeOf(context)?.motion;
    if (motion == null) return child;
    return AnimatedBuilder(
      animation: motion.animation,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, motion.partOffset(index)),
        child: fades
            ? Opacity(
                opacity: motion.partOpacity(index),
                alwaysIncludeSemantics: true,
                child: child,
              )
            : child,
      ),
      child: child,
    );
  }
}

/// Around Now playing's cover: where the flight lands and starts.
class BigCoverPlace extends StatelessWidget {
  const BigCoverPlace({super.key, required this.radius, this.drawnSize, required this.child});

  final double radius;

  /// See [CoverPlaceBox.drawnSize].
  final double? drawnSize;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final flight = NowPlayingOpening.maybeOf(context)?.flight;
    if (flight == null) return child;
    return CoverPlaceBox(place: flight.big, radius: radius, drawnSize: drawnSize, child: child);
  }
}
