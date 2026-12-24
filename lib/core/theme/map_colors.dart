import 'package:flutter/material.dart';

import 'oklch.dart';

/// The colours of the music map's town, made from the theme's own colours: a sunny day in a light
/// theme, an evening with lit windows in a dark one.
@immutable
class MapColors {
  factory MapColors.of(BuildContext context) => MapColors.from(Theme.of(context).colorScheme);

  factory MapColors.from(ColorScheme scheme) => MapColors._(
    isDark: scheme.brightness == Brightness.dark,
    primary: scheme.primary,
    surface: scheme.surface,
    onSurface: scheme.onSurface,
    onSurfaceVariant: scheme.onSurfaceVariant,
  );

  MapColors._({
    required this.isDark,
    required this.primary,
    required this.surface,
    required this.onSurface,
    required this.onSurfaceVariant,
  });

  final bool isDark;
  final Color primary;

  /// Also the board of a sign, with [onSurface] for its name and [onSurfaceVariant] for its count.
  final Color surface;
  final Color onSurface;
  final Color onSurfaceVariant;

  /// How far each kind's lightness lies above the theme colour's, its chroma and its hue, in the
  /// order of the kinds of music.
  static const _kinds = <({double lighter, double chroma, double hue})>[
    (lighter: 0, chroma: 0.14, hue: 260), // calm piano
    (lighter: 0.06, chroma: 0.14, hue: 305), // strings and orchestra
    (lighter: 0, chroma: 0.14, hue: 195), // film and game music
    (lighter: 0.06, chroma: 0.14, hue: 150), // ambient and drifting
    (lighter: 0.04, chroma: 0.14, hue: 345), // soft ballads
    (lighter: 0.08, chroma: 0.14, hue: 70), // jazz and acoustic
    (lighter: 0.10, chroma: 0.14, hue: 105), // bright pop
    (lighter: -0.04, chroma: 0.11, hue: 228), // dance beats
    (lighter: 0, chroma: 0.17, hue: 25), // loud rock
  ];

  /// The colours of each kind's neighbourhood, by the index of the kind. A part of a kind has the
  /// kind's colours.
  late final List<NeighbourhoodColors> neighbourhoods = [
    for (final kind in _kinds)
      NeighbourhoodColors._(
        oklch(oklchLightnessOf(primary) + kind.lighter, kind.chroma, kind.hue),
        this,
      ),
  ];

  late final Color grass = isDark
      ? mixOklab(oklch(0.36, 0.05, 165), surface, 0.45)
      : mixOklab(oklch(0.88, 0.08, 130), surface, 0.66);

  /// Where the light falls on the grass.
  late final Color grassGlow = mixOklab(grass, isDark ? oklch(0.3, 0.06, 270) : surface, 0.7);
  late final Color tree = isDark
      ? mixOklab(oklch(0.4, 0.07, 160), surface, 0.7)
      : mixOklab(oklch(0.64, 0.12, 138), surface, 0.85);
  late final Color road = mixOklab(onSurface, surface, isDark ? 0.14 : 0.09);
  late final Color roadLine = isDark
      ? litWindow.withValues(alpha: 0.3)
      : surface.withValues(alpha: 0.85);
  late final Color shade = isDark
      ? Colors.black.withValues(alpha: 0.3)
      : onSurface.withValues(alpha: 0.12);
  late final Color fountain = mixOklab(oklch(0.75, 0.09, 230), surface, 0.6);

  late final Color litWindow = oklch(0.87, 0.13, 82);
  late final Color darkWindow = mixOklab(onSurface, surface, isDark ? 0.10 : 0.22);

  /// The bars of the playing mark, on [litWindow].
  static final Color onLitWindow = oklch(0.3, 0.06, 60);

  /// The light round the song playing.
  static final Color playingGlow = oklch(0.85, 0.15, 75);

  /// A window that is lit in the evening only.
  Color get eveningWindow => isDark ? litWindow : darkWindow;

  late final Color smoke = onSurface.withValues(alpha: isDark ? 0.20 : 0.14);
  late final Color bird = onSurface.withValues(alpha: 0.55);
  static final Color signShadow = Colors.black.withValues(alpha: 0.25);

  @override
  bool operator ==(Object other) =>
      other is MapColors &&
      other.isDark == isDark &&
      other.primary == primary &&
      other.surface == surface &&
      other.onSurface == onSurface &&
      other.onSurfaceVariant == onSurfaceVariant;

  @override
  int get hashCode => Object.hash(isDark, primary, surface, onSurface, onSurfaceVariant);
}

/// One neighbourhood: every part of it is the kind's [base] colour mixed with the page's.
class NeighbourhoodColors {
  NeighbourhoodColors._(this.base, MapColors map)
    : ground = mixOklab(base, map.surface, map.isDark ? 0.20 : 0.24),
      groundEdge = base.withValues(alpha: 0.40),
      square = mixOklab(map.road, map.surface, 0.80),
      squareEdge = base.withValues(alpha: 0.30),
      wall = mixOklab(base, map.surface, map.isDark ? 0.32 : 0.10),
      sideWall = mixOklab(base, map.surface, map.isDark ? 0.20 : 0.34),
      roof = mixOklab(base, map.onSurface, map.isDark ? 0.58 : 0.82),
      eave = mixOklab(base, map.onSurface, map.isDark ? 0.44 : 0.68),
      chimney = mixOklab(base, map.onSurface, 0.40),
      door = mixOklab(base, map.onSurface, 0.55),
      signEdge = base.withValues(alpha: 0.65),
      coverRing = mixOklab(base, map.surface, 0.80);

  final Color base;
  final Color ground;
  final Color groundEdge;
  final Color square;
  final Color squareEdge;
  final Color wall;
  final Color sideWall;
  final Color roof;
  final Color eave;
  final Color chimney;
  final Color door;
  final Color signEdge;

  /// Round each song's cover when the neighbourhood is open.
  final Color coverRing;
}
