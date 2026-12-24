import 'package:flutter/material.dart';

import 'oklch.dart';

typedef _GenreColor = ({double lighter, double chroma, double hue});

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

  /// How far each genre's lightness lies above the theme colour's, its chroma and its hue, by the
  /// genre's name in `assets/labels/discogs400_styles.json`.
  static const _genres = <String, _GenreColor>{
    'Rock': (lighter: 0, chroma: 0.17, hue: 25),
    'Pop': (lighter: 0.10, chroma: 0.14, hue: 105),
    'Electronic': (lighter: -0.04, chroma: 0.11, hue: 228),
    'Jazz': (lighter: 0.08, chroma: 0.14, hue: 70),
    'Classical': (lighter: 0.06, chroma: 0.14, hue: 305),
    'Stage & Screen': (lighter: 0, chroma: 0.14, hue: 195),
    'Blues': (lighter: 0, chroma: 0.14, hue: 260),
    'Funk / Soul': (lighter: 0.04, chroma: 0.14, hue: 345),
    'Folk, World, & Country': (lighter: 0.06, chroma: 0.14, hue: 150),
    'Hip Hop': (lighter: 0.02, chroma: 0.14, hue: 283),
    'Latin': (lighter: 0.04, chroma: 0.14, hue: 48),
    'Reggae': (lighter: 0.08, chroma: 0.14, hue: 128),
    'Brass & Military': (lighter: 0.08, chroma: 0.14, hue: 88),
    "Children's": (lighter: 0.06, chroma: 0.14, hue: 5),
  };

  /// Songs without a genre: nearly grey.
  static const _GenreColor _noGenre = (lighter: 0, chroma: 0.02, hue: 260);

  late final Map<String, NeighbourhoodColors> _byGenre = _genres.map(
    (genre, color) => MapEntry(genre, _neighbourhood(color)),
  );
  late final NeighbourhoodColors _other = _neighbourhood(_noGenre);

  NeighbourhoodColors _neighbourhood(_GenreColor color) => NeighbourhoodColors._(
    oklch(oklchLightnessOf(primary) + color.lighter, color.chroma, color.hue),
    this,
  );

  /// The colours of the neighbourhoods of [genre]: its own and those of its styles.
  NeighbourhoodColors ofGenre(String genre) => _byGenre[genre] ?? _other;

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

/// One neighbourhood: every part of it is the genre's [base] colour mixed with the page's.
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
