import 'dart:math' as math;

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
    'Hip Hop': (lighter: 0.02, chroma: 0.14, hue: 50),
    'Jazz': (lighter: 0.08, chroma: 0.14, hue: 75),
    'Brass & Military': (lighter: 0.02, chroma: 0.05, hue: 90),
    'Pop': (lighter: 0.10, chroma: 0.14, hue: 105),
    'Reggae': (lighter: 0.06, chroma: 0.14, hue: 130),
    'Folk, World, & Country': (lighter: 0.06, chroma: 0.14, hue: 150),
    'Stage & Screen': (lighter: 0, chroma: 0.14, hue: 195),
    'Electronic': (lighter: -0.04, chroma: 0.11, hue: 228),
    'Classical': (lighter: 0, chroma: 0.14, hue: 260),
    'Blues': (lighter: -0.08, chroma: 0.14, hue: 280),
    "Children's": (lighter: 0.08, chroma: 0.14, hue: 305),
    'Funk / Soul': (lighter: 0.04, chroma: 0.14, hue: 330),
    'Latin': (lighter: 0.04, chroma: 0.14, hue: 355),
  };

  /// Songs without a genre: nearly grey.
  static const _GenreColor _noGenre = (lighter: 0, chroma: 0.02, hue: 260);

  /// How many shades the styles of a genre take by turns.
  static const styleShades = 3;

  /// What each shade adds to the genre's lightness, and the share of its chroma it keeps. Shade 0 is
  /// the genre itself.
  static const _dayShades = [
    (lighter: 0.0, chroma: 1.0),
    (lighter: -0.06, chroma: 0.9),
    (lighter: -0.12, chroma: 0.85),
    (lighter: 0.05, chroma: 0.8),
  ];
  static const _eveningShades = [
    (lighter: 0.0, chroma: 1.0),
    (lighter: 0.08, chroma: 0.85),
    (lighter: -0.07, chroma: 0.9),
    (lighter: 0.15, chroma: 0.75),
  ];

  /// An icon in the colour of [surface] stands on a genre's base colour.
  static const _leastIconContrast = 3.0;
  static const _lightnessStep = 0.01;

  /// Lighter shades would all turn into the same near white.
  static const _mostLightness = 0.95;

  late final Map<String, List<NeighbourhoodColors>> _byGenre = _genres.map(
    (genre, color) => MapEntry(genre, _shadesOf(color)),
  );
  late final List<NeighbourhoodColors> _other = _shadesOf(_noGenre);

  /// All shades move together until an icon can be seen on each of them, so they stay as far apart.
  List<NeighbourhoodColors> _shadesOf(_GenreColor color) {
    final shades = isDark ? _eveningShades : _dayShades;
    final away = isDark ? _lightnessStep : -_lightnessStep;
    final brightest = shades.map((shade) => shade.lighter).reduce(math.max);
    var lightness = math.min(oklchLightnessOf(primary) + color.lighter, _mostLightness - brightest);
    List<Color> bases() => [
      for (final shade in shades)
        oklch(lightness + shade.lighter, color.chroma * shade.chroma, color.hue),
    ];
    var all = bases();
    while (lightness > 0 &&
        lightness < 1 &&
        all.any((base) => _contrast(base, surface) < _leastIconContrast)) {
      lightness += away;
      all = bases();
    }
    return [for (final base in all) NeighbourhoodColors._(base, this)];
  }

  /// A walk over the town: its line, and the board of its stop numbers with words in [surface]. The
  /// theme colour's hue, as strong in every theme.
  late final Color walk = _walkColour();

  static const _walkDay = (lightness: 0.55, chroma: 0.16);
  static const _walkEvening = (lightness: 0.82, chroma: 0.14);
  static const _leastTextContrast = 4.5;

  /// The line is wide, but thin enough to need what an icon needs.
  static const _leastLineContrast = 3.0;

  Color _walkColour() {
    final (:lightness, :chroma) = isDark ? _walkEvening : _walkDay;
    final hue = oklchHueOf(primary);
    final away = isDark ? _lightnessStep : -_lightnessStep;
    var at = lightness;
    var colour = oklch(at, chroma, hue);
    while (at > 0 &&
        at < 1 &&
        (_contrast(colour, surface) < _leastTextContrast ||
            _contrast(colour, grass) < _leastLineContrast)) {
      at += away;
      colour = oklch(at, chroma, hue);
    }
    return colour;
  }

  static double _contrast(Color a, Color b) {
    final (one, other) = (a.computeLuminance(), b.computeLuminance());
    return (math.max(one, other) + 0.05) / (math.min(one, other) + 0.05);
  }

  /// The colours of a neighbourhood of [genre]: its own, or for one of its styles those of [shade]
  /// (`mapKindShades`).
  NeighbourhoodColors ofGenre(String genre, {int shade = 0}) => (_byGenre[genre] ?? _other)[shade];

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
