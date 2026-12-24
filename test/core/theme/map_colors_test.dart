import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/core/theme/map_colors.dart';
import 'package:music_player/core/theme/oklch.dart';
import 'package:music_player/data/music_map/map_kind.dart';

double _contrast(Color a, Color b) {
  final (one, other) = (a.computeLuminance(), b.computeLuminance());
  final (light, dark) = one > other ? (one, other) : (other, one);
  return (light + 0.05) / (dark + 0.05);
}

MapColors _colorsOf(AppThemeChoice theme, Brightness brightness) =>
    MapColors.from(buildAppTheme(theme, brightness).colorScheme);

void main() {
  test('mixOklab: black and white meet in the grey half way, and the ends stay', () {
    final grey = mixOklab(Colors.black, Colors.white, 0.5);
    expect(oklchLightnessOf(grey), closeTo(0.5, 0.01));
    expect(oklchChromaAndHue(grey).chroma, lessThan(0.002));
    const red = Color(0xFFCC3322);
    expect(mixOklab(red, Colors.white, 1).toARGB32(), red.toARGB32());
    expect(mixOklab(red, Colors.white, 0).toARGB32(), Colors.white.toARGB32());
  });

  for (final theme in AppThemeChoice.values) {
    for (final brightness in Brightness.values) {
      test('${theme.name}, ${brightness.name}: the words on a sign are easy to read', () {
        final colors = _colorsOf(theme, brightness);
        expect(_contrast(colors.onSurface, colors.surface), greaterThanOrEqualTo(4.5));
        expect(_contrast(colors.onSurfaceVariant, colors.surface), greaterThanOrEqualTo(4.5));
      });
    }
  }

  for (final theme in AppThemeChoice.values) {
    for (final brightness in Brightness.values) {
      test('${theme.name}, ${brightness.name}: every genre and "Other music" has its colours', () {
        final colors = _colorsOf(theme, brightness);
        final own = [
          for (final genre in MapKind.genres) colors.ofGenre(genre),
          colors.ofGenre(MapKind.other.genre),
        ];
        for (final part in <Color Function(NeighbourhoodColors)>[(c) => c.base, (c) => c.ground]) {
          expect(own.map(part).toSet(), hasLength(MapKind.genres.length + 1));
        }
      });
    }
  }

  for (final theme in AppThemeChoice.values) {
    for (final brightness in Brightness.values) {
      test('${theme.name}, ${brightness.name}: icons show on every shade, and shades differ', () {
        final colors = _colorsOf(theme, brightness);
        for (final genre in [...MapKind.genres, MapKind.other.genre]) {
          final bases = [
            for (var shade = 0; shade <= MapColors.styleShades; shade++)
              colors.ofGenre(genre, shade: shade).base,
          ];
          for (final (i, base) in bases.indexed) {
            expect(_contrast(base, colors.surface), greaterThanOrEqualTo(3), reason: '$genre $i');
            for (final other in bases.skip(i + 1)) {
              final apart = (oklchLightnessOf(base) - oklchLightnessOf(other)).abs();
              expect(apart, greaterThan(0.03), reason: genre);
            }
          }
        }
      });
    }
  }

  for (final theme in AppThemeChoice.values) {
    for (final brightness in Brightness.values) {
      test('${theme.name}, ${brightness.name}: a walk shows on the grass and on the signs', () {
        final colors = _colorsOf(theme, brightness);
        // The numbers are words in the sign's colour on the walk's.
        expect(_contrast(colors.walk, colors.surface), greaterThanOrEqualTo(4.5));
        for (final grass in [colors.grass, colors.grassGlow]) {
          expect(_contrast(colors.walk, grass), greaterThanOrEqualTo(3));
        }
      });
    }
  }

  test('evening windows are lit in a dark theme only', () {
    final day = _colorsOf(AppThemeChoice.system, Brightness.light);
    final evening = _colorsOf(AppThemeChoice.system, Brightness.dark);
    expect(day.eveningWindow, day.darkWindow);
    expect(evening.eveningWindow, evening.litWindow);
  });

  test('the same theme gives equal colours, another theme does not', () {
    MapColors light() => _colorsOf(AppThemeChoice.system, Brightness.light);
    expect(light(), light());
    expect(light(), isNot(_colorsOf(AppThemeChoice.system, Brightness.dark)));
  });
}
