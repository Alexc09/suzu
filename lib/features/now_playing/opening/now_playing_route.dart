import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/cover_flight/cover_place.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/pushed_view_transitions.dart';
import 'cover_flight.dart';
import 'flying_cover.dart';
import 'opening_motion.dart';
import 'opening_part.dart';
import 'page_drag.dart';

/// Now playing's own route: the mini player's cover grows into the big one while the page fades in,
/// and flies back when it closes. The pages behind are drawn only while they can be seen: during
/// both motions and while the page is pulled down.
///
/// Not a [Hero]: that measures the size of the place it flies to only once, and Now playing's cover
/// gets its final size when the song's tags have loaded.
class NowPlayingRoute extends PageRoute<void> implements KeepsOwnSideInsets {
  NowPlayingRoute({required this.builder}) : super(fullscreenDialog: true);

  final WidgetBuilder builder;

  late final CoverFlight _flight;
  late final OpeningMotion _motion;
  late final PageDrag _drag;
  late final bool _isReduced;

  /// False over a sheet or a menu: the mini player lies under its dim layer.
  bool _isOverPage = false;
  bool _hasOpened = false;

  @override
  bool get maintainState => true;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  /// Flutter keeps a new page off the stage for one frame, to measure its [Hero]s. There are none
  /// here, and in that frame the cover would be gone from both places.
  @override
  set offstage(bool value) {}

  /// Read when the opening has finished, and whenever [_drag] starts or ends.
  @override
  bool get opaque => !_drag.isActive;

  @override
  Duration get transitionDuration => OpeningMotion.openingTime(isReduced: _isReduced);

  @override
  Duration get reverseTransitionDuration => OpeningMotion.closingTime(isReduced: _isReduced);

  @override
  void install() {
    final context = navigator!.context;
    _isReduced = AppMotion.isReduced(context);
    _drag = PageDrag(vsync: navigator!, onChanged: _onDragChanged);
    _flight = CoverFlight(
      ProviderScope.containerOf(context, listen: false).read(miniCoverPlaceProvider),
    );
    super.install();
    _motion = OpeningMotion(animation: controller!, isReduced: _isReduced);
    controller!.addListener(_onTick);
  }

  /// Both ways take their full time, also when the closing starts half-way through the opening.
  @override
  Simulation createSimulation({required bool forward}) => _SteadySimulation(
    from: controller!.value,
    to: forward ? 1 : 0,
    duration: forward ? transitionDuration : reverseTransitionDuration,
  );

  /// Comes right after [didPush], before the first frame.
  @override
  void didChangePrevious(Route<dynamic>? previousRoute) {
    super.didChangePrevious(previousRoute);
    _isOverPage = previousRoute is PageRoute;
    if (_hasOpened) return;
    _hasOpened = true;
    if (_canFly) _flight.startOpening();
  }

  @override
  bool didPop(void result) {
    _motion.startClosing();
    if (_canFly) _flight.startClosing();
    return super.didPop(result);
  }

  bool get _canFly => _isOverPage && !_isReduced;

  void _onTick() {
    _motion.isFlightOver ? _flight.end() : _flight.advance(_motion.flightProgress);
  }

  void _onDragChanged() {
    if (!isActive) return;
    if (controller!.isCompleted) overlayEntries.first.opaque = opaque;
    changedInternalState();
  }

  @override
  void dispose() {
    _flight.end();
    _drag.dispose();
    super.dispose();
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => Semantics(scopesRoute: true, explicitChildNodes: true, child: builder(context));

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // The theme's part: how a page on top (the Queue) covers this one.
    final page = Theme.of(context).pageTransitionsTheme.buildTransitions<void>(
      this,
      context,
      kAlwaysCompleteAnimation,
      secondaryAnimation,
      child,
    );
    return NowPlayingOpening(
      motion: _motion,
      flight: _flight,
      drag: _drag,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: Listenable.merge([_motion.animation, _drag.animation]),
            builder: (context, page) => Transform.translate(
              offset: Offset(0, _drag.offset),
              // Around the page with its glass, which reads the page's own background.
              child: Opacity(
                opacity: _motion.pageOpacity,
                alwaysIncludeSemantics: true,
                child: page,
              ),
            ),
            child: page,
          ),
          FlyingCover(flight: _flight, animation: _motion.animation),
        ],
      ),
    );
  }
}

/// Time itself: the parts of [OpeningMotion] have their own curves.
class _SteadySimulation extends Simulation {
  _SteadySimulation({required this.from, required this.to, required Duration duration})
    : _seconds = duration.inMicroseconds / Duration.microsecondsPerSecond;

  final double from;
  final double to;
  final double _seconds;

  @override
  double x(double time) => from + (to - from) * (time / _seconds).clamp(0.0, 1.0);

  @override
  double dx(double time) => isDone(time) ? 0 : (to - from) / _seconds;

  @override
  bool isDone(double time) => time >= _seconds;
}
