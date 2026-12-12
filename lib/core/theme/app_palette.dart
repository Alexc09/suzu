import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'oklch.dart';

/// The colour tokens of one theme in one brightness (spec §1.1 and §1.2).
///
/// Field names are the Material 3 roles the spec maps each prototype variable to; the
/// prototype's CSS name is in each comment so the two can be compared.
@immutable
class AppPalette {
  const AppPalette({
    required this.brightness,
    required this.hue,
    required this.surface,
    required this.surfaceContainer,
    required this.surfaceContainerHigh,
    required this.primary,
    required this.onPrimary,
    required this.secondaryContainer,
    required this.onSecondaryContainer,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.outlineVariant,
    required this.inverseSurface,
    required this.onInverseSurface,
    required this.inversePrimary,
    required this.scrim,
    required this.shadows,
    required this.miniPlayer,
    this.isPastel = false,
  });

  final Brightness brightness;

  /// `--h`: the OKLCH hue of what is only tinted, like the fades on pictures.
  final double hue;

  /// `--bg`: page background.
  final Color surface;

  /// `--sc`: cards, nav bar, sheets.
  final Color surfaceContainer;

  /// `--sch`: mini player, menus, search field.
  final Color surfaceContainerHigh;

  /// `--primary`.
  final Color primary;

  /// `--on-primary`.
  final Color onPrimary;

  /// `--sec`: nav indicator, tonal buttons, confident tag chips.
  final Color secondaryContainer;

  /// `--on-sec`.
  final Color onSecondaryContainer;

  /// `--on`: main text.
  final Color onSurface;

  /// `--muted`: secondary text and icons.
  final Color onSurfaceVariant;

  /// `--outline`: borders and dividers (light, so it maps to outlineVariant).
  final Color outlineVariant;

  /// `--inv`: snackbar, tooltips.
  final Color inverseSurface;

  /// `--on-inv`.
  final Color onInverseSurface;

  /// `--inv-primary`: snackbar action.
  final Color inversePrimary;

  /// `--scrim`: behind sheets (alpha included).
  final Color scrim;

  /// `--shadow`: only on floating things (mini player, menus, snackbar, Now playing cover).
  final List<BoxShadow> shadows;

  /// `--mini-bg`: the mini player, as the Theme list shows it.
  final Color miniPlayer;

  /// Candy, Sky, Cloud or Fox: the surfaces are clearly tinted.
  final bool isPastel;

  /// Row dividers: `--outline` mixed 55% with transparent (spec §1.1).
  Color get divider => outlineVariant.withValues(alpha: outlineVariant.a * _dividerOpacity);

  static const double _dividerOpacity = 0.55;

  bool get isDark => brightness == Brightness.dark;

  /// AMOLED black (Settings › Look › Theme): this dark palette with a pure black page and
  /// near-black cards tinted by its own [primary] (tonal-app.css `[data-amoled]`).
  AppPalette toAmoledBlack() {
    assert(isDark, 'AMOLED black is a variant of the dark palette.');
    return AppPalette(
      brightness: brightness,
      hue: hue,
      surface: _black,
      surfaceContainer: mixWithBlack(primary, _amoledContainerShare),
      surfaceContainerHigh: mixWithBlack(primary, _amoledContainerHighShare),
      primary: primary,
      onPrimary: onPrimary,
      secondaryContainer: secondaryContainer,
      onSecondaryContainer: onSecondaryContainer,
      onSurface: onSurface,
      onSurfaceVariant: onSurfaceVariant,
      outlineVariant: outlineVariant,
      inverseSurface: inverseSurface,
      onInverseSurface: onInverseSurface,
      inversePrimary: inversePrimary,
      scrim: scrim,
      shadows: shadows,
      miniPlayer: mixWithBlack(primary, _amoledMiniPlayerShare),
    );
  }

  static const Color _black = Color(0xFF000000);
  static const double _amoledContainerShare = 0.09;
  static const double _amoledContainerHighShare = 0.15;
  static const double _amoledMiniPlayerShare = 0.14;

  @override
  bool operator ==(Object other) =>
      other is AppPalette &&
      other.brightness == brightness &&
      other.hue == hue &&
      other.surface == surface &&
      other.surfaceContainer == surfaceContainer &&
      other.surfaceContainerHigh == surfaceContainerHigh &&
      other.primary == primary &&
      other.onPrimary == onPrimary &&
      other.secondaryContainer == secondaryContainer &&
      other.onSecondaryContainer == onSecondaryContainer &&
      other.onSurface == onSurface &&
      other.onSurfaceVariant == onSurfaceVariant &&
      other.outlineVariant == outlineVariant &&
      other.inverseSurface == inverseSurface &&
      other.onInverseSurface == onInverseSurface &&
      other.inversePrimary == inversePrimary &&
      other.scrim == scrim &&
      other.miniPlayer == miniPlayer &&
      other.isPastel == isPastel &&
      _sameShadows(other.shadows, shadows);

  @override
  int get hashCode => Object.hash(brightness, hue, surface, primary, onSurface, isPastel);

  static bool _sameShadows(List<BoxShadow> a, List<BoxShadow> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// One OKLCH lightness and chroma pair; the hue comes from the theme (spec §1.1).
class _LightnessChroma {
  const _LightnessChroma(this.lightness, this.chroma);
  final double lightness;
  final double chroma;

  Color at(double hue, [double opacity = 1]) => oklch(lightness, chroma, hue, opacity);
}

/// The default hue when the cover has too little colour, or no song plays (spec §1.1).
const double tonalDefaultHue = 250;

/// The Tonal theme: every token is a fixed OKLCH lightness and chroma at one shared hue.
abstract final class TonalPalette {
  // Light values (tonal-app.css `[data-theme="light"]`).
  static const _lightSurface = _LightnessChroma(0.985, 0.008);
  static const _lightContainer = _LightnessChroma(0.955, 0.018);
  static const _lightContainerHigh = _LightnessChroma(0.93, 0.025);
  static const _lightPrimary = _LightnessChroma(0.47, 0.13);
  static const _lightOnPrimary = _LightnessChroma(0.99, 0.005);
  static const _lightSecondaryContainer = _LightnessChroma(0.89, 0.045);
  static const _lightOnSecondaryContainer = _LightnessChroma(0.24, 0.05);
  static const _lightOnSurface = _LightnessChroma(0.22, 0.02);
  static const _lightOnSurfaceVariant = _LightnessChroma(0.45, 0.02);
  static const _lightOutline = _LightnessChroma(0.80, 0.02);
  static const _lightInverseSurface = _LightnessChroma(0.30, 0.02);
  static const _lightOnInverseSurface = _LightnessChroma(0.95, 0.01);
  static const _lightInversePrimary = _LightnessChroma(0.82, 0.10);
  static const _lightScrim = _LightnessChroma(0.20, 0.02);
  static const _lightScrimOpacity = 0.38;
  static const _lightShadowNear = _LightnessChroma(0.30, 0.03);
  static const _lightShadowFar = _LightnessChroma(0.30, 0.05);
  static const _lightShadowOpacity = 0.12;

  // Dark values (tonal-app.css `[data-theme="dark"]`).
  static const _darkSurface = _LightnessChroma(0.17, 0.012);
  static const _darkContainer = _LightnessChroma(0.22, 0.018);
  static const _darkContainerHigh = _LightnessChroma(0.26, 0.022);
  static const _darkPrimary = _LightnessChroma(0.82, 0.10);
  static const _darkOnPrimary = _LightnessChroma(0.25, 0.06);
  static const _darkSecondaryContainer = _LightnessChroma(0.33, 0.05);
  static const _darkOnSecondaryContainer = _LightnessChroma(0.92, 0.03);
  static const _darkOnSurface = _LightnessChroma(0.93, 0.01);
  static const _darkOnSurfaceVariant = _LightnessChroma(0.72, 0.02);
  static const _darkOutline = _LightnessChroma(0.40, 0.02);
  static const _darkInverseSurface = _LightnessChroma(0.90, 0.015);
  static const _darkOnInverseSurface = _LightnessChroma(0.22, 0.02);
  static const _darkInversePrimary = _LightnessChroma(0.47, 0.13);

  static AppPalette light([double hue = tonalDefaultHue]) {
    return AppPalette(
      brightness: Brightness.light,
      hue: hue,
      surface: _lightSurface.at(hue),
      surfaceContainer: _lightContainer.at(hue),
      surfaceContainerHigh: _lightContainerHigh.at(hue),
      primary: _lightPrimary.at(hue),
      onPrimary: _lightOnPrimary.at(hue),
      secondaryContainer: _lightSecondaryContainer.at(hue),
      onSecondaryContainer: _lightOnSecondaryContainer.at(hue),
      onSurface: _lightOnSurface.at(hue),
      onSurfaceVariant: _lightOnSurfaceVariant.at(hue),
      outlineVariant: _lightOutline.at(hue),
      inverseSurface: _lightInverseSurface.at(hue),
      onInverseSurface: _lightOnInverseSurface.at(hue),
      inversePrimary: _lightInversePrimary.at(hue),
      scrim: _lightScrim.at(hue, _lightScrimOpacity),
      shadows: lightShadows(
        _lightShadowNear.at(hue, _lightShadowOpacity),
        _lightShadowFar.at(hue, _lightShadowOpacity),
      ),
      miniPlayer: _lightContainerHigh.at(hue),
    );
  }

  static AppPalette dark([double hue = tonalDefaultHue]) {
    return AppPalette(
      brightness: Brightness.dark,
      hue: hue,
      surface: _darkSurface.at(hue),
      surfaceContainer: _darkContainer.at(hue),
      surfaceContainerHigh: _darkContainerHigh.at(hue),
      primary: _darkPrimary.at(hue),
      onPrimary: _darkOnPrimary.at(hue),
      secondaryContainer: _darkSecondaryContainer.at(hue),
      onSecondaryContainer: _darkOnSecondaryContainer.at(hue),
      onSurface: _darkOnSurface.at(hue),
      onSurfaceVariant: _darkOnSurfaceVariant.at(hue),
      outlineVariant: _darkOutline.at(hue),
      inverseSurface: _darkInverseSurface.at(hue),
      onInverseSurface: _darkOnInverseSurface.at(hue),
      inversePrimary: _darkInversePrimary.at(hue),
      scrim: darkScrim,
      shadows: darkShadows,
      miniPlayer: _darkContainerHigh.at(hue),
    );
  }
}

/// Dark scrim for every theme: black at 55% (spec §1.1).
const Color darkScrim = Color(0x8C000000);

/// Dark shadow for every theme: `0 1 2` black 40% plus `0 8 22` black 35% (spec §1.5).
const List<BoxShadow> darkShadows = [
  BoxShadow(color: Color(0x66000000), offset: Offset(0, 1), blurRadius: 2),
  BoxShadow(color: Color(0x59000000), offset: Offset(0, 8), blurRadius: 22),
];

/// Light shadow: `0 1 2` plus `0 6 18`, both a dark tint of the theme (spec §1.5).
List<BoxShadow> lightShadows(Color near, Color far) => [
  BoxShadow(color: near, offset: const Offset(0, 1), blurRadius: 2),
  BoxShadow(color: far, offset: const Offset(0, 6), blurRadius: 18),
];
