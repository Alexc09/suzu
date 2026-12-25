import 'dart:ui';

/// One house in a box of 100 × 100: the front wall and gable face us, the side wall and the roof go
/// back to the right.
abstract final class HouseShape {
  static const double boxSize = 100;

  static final Path sideWall = _shape(const [(66, 50), (94, 38), (94, 82), (66, 94)]);
  static final Path front = _shape(const [(8, 50), (66, 50), (66, 94), (8, 94)]);
  static final Path gable = _shape(const [(4, 52), (37, 16), (70, 52)]);
  static final Path roof = _shape(const [(37, 16), (65, 4), (98, 40), (70, 52)]);
  static final Path eave = _shape(const [(4, 52), (37, 16), (40, 19), (9, 53)]);
  static final Path chimney = _shape(const [(76, 12), (84, 12), (84, 27), (76, 30)]);
  static final Path door = _shape(const [(30, 74), (43, 74), (43, 94), (30, 94)]);

  /// Two in the side wall, then two in the front.
  static final List<Path> windows = [
    _shape(const [(72, 58), (79, 55), (79, 65), (72, 68)]),
    _shape(const [(84, 53), (91, 50), (91, 60), (84, 63)]),
    _shape(const [(14, 60), (26, 60), (26, 71), (14, 71)]),
    _shape(const [(47, 60), (59, 60), (59, 71), (47, 71)]),
  ];

  /// The edge of the whole house against the ground.
  static final Path outline = [
    front,
    gable,
    roof,
    eave,
    chimney,
  ].fold(sideWall, (whole, part) => Path.combine(PathOperation.union, whole, part));

  /// The puffs of smoke over the chimney.
  static const List<({Offset centre, double radius})> smoke = [
    (centre: Offset(80, 6), radius: 4),
    (centre: Offset(83, -3), radius: 5),
    (centre: Offset(79, -13), radius: 6),
  ];

  static Path _shape(List<(double, double)> corners) =>
      Path()..addPolygon([for (final (x, y) in corners) Offset(x, y)], true);
}
