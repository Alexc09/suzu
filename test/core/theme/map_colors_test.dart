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

  test('every kind of music has its own colour', () {
    for (final brightness in Brightness.values) {
      final colors = _colorsOf(AppThemeChoice.system, brightness);
      expect(colors.neighbourhoods, hasLength(MapKind.values.length));
      expect({for (final n in colors.neighbourhoods) n.ground}, hasLength(MapKind.values.length));
    }
  });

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
