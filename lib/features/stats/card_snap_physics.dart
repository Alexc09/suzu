import 'package:flutter/widgets.dart';

/// Stops on a card, and passes one card at most per swipe.
class CardSnapPhysics extends ScrollPhysics {
  const CardSnapPhysics({required this.step, super.parent});

  final double step;

  @override
  CardSnapPhysics applyTo(ScrollPhysics? ancestor) =>
      CardSnapPhysics(step: step, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    final isPastEnd =
        (velocity <= 0 && position.pixels <= position.minScrollExtent) ||
        (velocity >= 0 && position.pixels >= position.maxScrollExtent);
    if (isPastEnd) return super.createBallisticSimulation(position, velocity);
    final tolerance = toleranceFor(position);
    var card = position.pixels / step;
    if (velocity < -tolerance.velocity) card -= 0.5;
    if (velocity > tolerance.velocity) card += 0.5;
    final target = (card.roundToDouble() * step).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if ((target - position.pixels).abs() < tolerance.distance) return null;
    return ScrollSpringSimulation(spring, position.pixels, target, velocity, tolerance: tolerance);
  }

  @override
  bool get allowImplicitScrolling => false;
}
