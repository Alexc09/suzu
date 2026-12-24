/// How the song bubbles move, to be set by feel. Lengths are in dp, speeds in dp per step of
/// 1/60 s.
class BubbleTuning {
  const BubbleTuning({
    this.friction = 0.9,
    this.pushToSpeed = 0.35,
    this.bounce = 0.6,
    this.gap = 8,
    this.fastestFlick = 28,
    this.heldStill = const Duration(milliseconds: 90),
    this.dragStart = 7,
    this.mostStepsPerFrame = 3,
    this.calmAfterSteps = 90,
    this.restAfterSteps = 180,
  });

  /// The part of its speed a bubble keeps each step.
  final double friction;

  /// The part of a push that becomes speed.
  final double pushToSpeed;

  /// The part of its speed that comes back from the edge.
  final double bounce;

  /// The smallest gap between two bubbles.
  final double gap;

  final double fastestFlick;

  /// Let go after holding still this long: no flick.
  final Duration heldStill;

  /// A finger that moved less than this is a tap.
  final double dragStart;

  /// After a slow frame the bubbles go on from where they were instead of catching up.
  final int mostStepsPerFrame;

  /// Without room for all, bubbles would push each other for ever. So this many steps after the
  /// finger's last move they stop sliding and are only pushed clear, and after
  /// [restAfterSteps] they stay as they are.
  final int calmAfterSteps;
  final int restAfterSteps;
}
