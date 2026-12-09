import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../core/theme/app_motion.dart';

/// The change between the cover and the lyrics or chords (design `.np-content.swap`): the cover flies and
/// grows or shrinks to its new place, and the rest fades in late. The head and the controls only
/// change their place. Between the lyrics and the chords only their own part fades in. Under "Remove
/// animations" there is just a short fade.
class CoverSwap {
  CoverSwap(TickerProvider vsync)
    : _flight = AnimationController(
        vsync: vsync,
        duration: AppMotion.flight.settleDuration,
        value: 1,
      ),
      _fade = AnimationController(vsync: vsync, duration: _fadeDuration, value: 1);

  static const Duration _fadeDuration = Duration(milliseconds: 420);

  /// `@keyframes npSwap`: nothing shows for the first 30%.
  static const double _fadeStart = 0.3;
  static const double _rise = 8;

  final AnimationController _flight;
  final AnimationController _fade;
  bool _isReduced = false;
  bool _isOnlyPane = false;

  /// Where the cover is on screen now, and where it was when the change began.
  Rect? coverRect;
  Rect? _from;

  /// [isOnlyPane]: from the lyrics to the chords or back, where the cover and title stay.
  void start(BuildContext context, {bool isOnlyPane = false}) {
    _isOnlyPane = isOnlyPane;
    _isReduced = AppMotion.isReduced(context);
    _from = coverRect;
    _fade
      ..duration = _isReduced ? AppMotion.reducedMotionFade : _fadeDuration
      ..forward(from: 0);
    if (!_isReduced && !isOnlyPane) _flight.forward(from: 0);
  }

  void dispose() {
    _flight.dispose();
    _fade.dispose();
  }

  /// [child], fading in late.
  Widget late(Widget child) => _late(child, isPane: false);

  /// [child], a part of the lyrics or the chords, fading in late.
  Widget latePane(Widget child) => _late(child, isPane: true);

  Widget _late(Widget child, {required bool isPane}) => AnimatedBuilder(
    animation: _fade,
    builder: (context, child) {
      final shown = _isOnlyPane && !isPane
          ? 1.0
          : _isReduced
          ? _fade.value
          : Curves.easeOut.transform(((_fade.value - _fadeStart) / (1 - _fadeStart)).clamp(0, 1));
      return Transform.translate(
        offset: Offset(0, _isReduced ? 0 : _rise * (1 - shown)),
        child: Opacity(opacity: shown, alwaysIncludeSemantics: true, child: child),
      );
    },
    child: child,
  );

  /// [child], the cover at its new place, flying there from the old one.
  Widget cover(Widget child) => _CoverFlight(
    flight: _flight.drive(CurveTween(curve: AppMotion.flight.curve)),
    from: () => _from,
    child: child,
  );
}

class _CoverFlight extends SingleChildRenderObjectWidget {
  const _CoverFlight({required this.flight, required this.from, required super.child});

  final Animation<double> flight;
  final ValueGetter<Rect?> from;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderCoverFlight(flight, from);

  @override
  void updateRenderObject(BuildContext context, _RenderCoverFlight renderObject) => renderObject
    ..flight = flight
    ..from = from;
}

/// Only paints elsewhere: layout, taps and the screen reader already use the new place.
class _RenderCoverFlight extends RenderProxyBox {
  _RenderCoverFlight(this._flight, this.from);

  ValueGetter<Rect?> from;

  Animation<double> _flight;
  set flight(Animation<double> value) {
    if (value == _flight) return;
    if (attached) _flight.removeListener(markNeedsPaint);
    _flight = value;
    if (attached) _flight.addListener(markNeedsPaint);
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _flight.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _flight.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final start = from();
    if (start == null || _flight.status == AnimationStatus.completed || size.isEmpty) {
      super.paint(context, offset);
      return;
    }
    final left = 1 - _flight.value;
    final shift = (start.topLeft - localToGlobal(Offset.zero)) * left;
    final scale = 1 + (start.width / size.width - 1) * left;
    context.pushTransform(
      needsCompositing,
      offset,
      Matrix4.translationValues(shift.dx, shift.dy, 0)..scaleByDouble(scale, scale, 1, 1),
      super.paint,
    );
  }
}
