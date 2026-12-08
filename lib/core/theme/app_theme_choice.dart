import 'package:flutter/material.dart';

import 'app_palette.dart';
import 'oklch.dart';
import 'pastel_palettes.dart';

/// The themes in Settings › Look › Theme, in the order of the list. Each one colours the whole app.
enum AppThemeChoice {
  system,
  light,
  dark,
  amoledBlack,
  candy,
  sky,
  cloud;

  /// Candy, Sky and Cloud are light also while the phone is dark.
  ThemeMode get themeMode => switch (this) {
    system => ThemeMode.system,
    dark || amoledBlack => ThemeMode.dark,
    light || candy || sky || cloud => ThemeMode.light,
  };

  AppPalette? get _pastel => switch (this) {
    candy => PastelPalettes.candy,
    sky => PastelPalettes.sky,
    cloud => PastelPalettes.cloud,
    system || light || dark || amoledBlack => null,
  };

  /// This theme's colours. [coverHue] is the hue of the playing song's cover; null when the colours
  /// don't follow the song.
  ///
  /// A pastel theme has no dark look: its [Brightness.dark] palette is only for words and buttons
  /// on a darkened picture (`darkThemeOf`), in the hue of its main colour.
  AppPalette palette(Brightness brightness, {double? coverHue}) {
    final pastel = _pastel;
    if (brightness == Brightness.dark) {
      final ownHue = pastel == null ? tonalDefaultHue : oklchHueOf(pastel.primary);
      final palette = TonalPalette.dark(coverHue ?? ownHue);
      return this == amoledBlack ? palette.toAmoledBlack() : palette;
    }
    if (pastel == null) return TonalPalette.light(coverHue ?? tonalDefaultHue);
    return coverHue == null ? pastel : PastelPalettes.withAccentHue(pastel, coverHue);
  }
}
