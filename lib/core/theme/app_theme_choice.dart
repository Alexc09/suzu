import 'package:flutter/material.dart';

import 'app_palette.dart';
import 'pastel_palettes.dart';

/// The themes in Settings › Look › Theme, in the order of the list. Each one colours the whole app.
enum AppThemeChoice {
  system,
  light,
  dark,
  amoledBlack,
  candy,
  sky,
  cloud,
  fox;

  /// Candy, Sky, Cloud and Fox are light also while the phone is dark.
  ThemeMode get themeMode => switch (this) {
    system => ThemeMode.system,
    dark || amoledBlack => ThemeMode.dark,
    light || candy || sky || cloud || fox => ThemeMode.light,
  };

  AppPalette? get _pastel => switch (this) {
    candy => PastelPalettes.candy,
    sky => PastelPalettes.sky,
    cloud => PastelPalettes.cloud,
    fox => PastelPalettes.fox,
    system || light || dark || amoledBlack => null,
  };

  /// Candy, Sky, Cloud or Fox: a theme with its own fixed colours, always light.
  bool get isPastel => _pastel != null;

  /// This theme's colours. [coverHue] is the hue of the playing song's cover; null when the colours
  /// don't follow the song, or its cover has no colour.
  ///
  /// A pastel theme has no dark look: its [Brightness.dark] palette is only for words and buttons
  /// on a darkened picture (`darkThemeOf`).
  AppPalette palette(Brightness brightness, {double? coverHue}) {
    final pastel = _pastel;
    if (brightness == Brightness.dark) {
      final ownHue = pastel?.hue ?? tonalDefaultHue;
      final palette = TonalPalette.dark(coverHue ?? ownHue);
      return this == amoledBlack ? palette.toAmoledBlack() : palette;
    }
    if (pastel == null) return TonalPalette.light(coverHue ?? tonalDefaultHue);
    return coverHue == null ? pastel : PastelPalettes.withCoverHue(pastel, coverHue);
  }

  /// The colours of Now playing where they differ from [palette]: a pastel theme with a [coverHue]
  /// takes them all from the cover there. Null in the themes that are not pastel.
  AppPalette? nowPlayingPalette({double? coverHue}) {
    final pastel = _pastel;
    if (pastel == null || coverHue == null) return pastel;
    return PastelPalettes.nowPlaying(pastel, coverHue);
  }
}
