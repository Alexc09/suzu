import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'app_palette.dart';

/// The four colour themes in Settings › Look › Colour theme (spec §1.2).
///
/// [tonal] follows the playing song's cover hue; the other three are fixed palettes made from
/// the user's reference images and stop the colours following the cover.
enum AppColorTheme {
  tonal,
  candy,
  sky,
  cloud;

  bool get followsCover => this == tonal;

  /// The palette for this theme. [tonalHue] is used by [tonal] only.
  AppPalette palette(Brightness brightness, {double tonalHue = tonalDefaultHue}) {
    final isDark = brightness == Brightness.dark;
    return switch (this) {
      tonal => isDark ? TonalPalette.dark(tonalHue) : TonalPalette.light(tonalHue),
      candy => isDark ? _candyDark : _candyLight,
      sky => isDark ? _skyDark : _skyLight,
      cloud => isDark ? _cloudDark : _cloudLight,
    };
  }
}

// Hex values from tonal-themes.css (spec §1.2 table). Dark fixed themes use the shared dark
// scrim and shadow; light ones have their own tinted scrim and shadow.

final _candyLight = AppPalette(
  brightness: Brightness.light,
  surface: const Color(0xFFFFF8F9),
  surfaceContainer: const Color(0xFFFEEDF0),
  surfaceContainerHigh: const Color(0xFFFCDCDF),
  primary: const Color(0xFFA8336B),
  onPrimary: const Color(0xFFFFFFFF),
  secondaryContainer: const Color(0xFFB0EFEF),
  onSecondaryContainer: const Color(0xFF0E4A4C),
  onSurface: const Color(0xFF2E1F2C),
  onSurfaceVariant: const Color(0xFF6A5467),
  outlineVariant: const Color(0xFFE2C2CC),
  inverseSurface: const Color(0xFF3A2737),
  onInverseSurface: const Color(0xFFFFEFF4),
  inversePrimary: const Color(0xFFF498C2),
  scrim: const Color.fromRGBO(46, 31, 44, 0.38),
  miniPlayerBackground: const Color(0xFFFEFFBF),
  shadows: lightShadows(
    const Color.fromRGBO(120, 50, 90, 0.12),
    const Color.fromRGBO(120, 50, 90, 0.12),
  ),
);

const _candyDark = AppPalette(
  brightness: Brightness.dark,
  surface: Color(0xFF1D161E),
  surfaceContainer: Color(0xFF281F2A),
  surfaceContainerHigh: Color(0xFF332836),
  primary: Color(0xFFF498C2),
  onPrimary: Color(0xFF4A1030),
  secondaryContainer: Color(0xFF1D4E50),
  onSecondaryContainer: Color(0xFFB0EFEF),
  onSurface: Color(0xFFF7EAF0),
  onSurfaceVariant: Color(0xFFC6B1C0),
  outlineVariant: Color(0xFF4E3E50),
  inverseSurface: Color(0xFFFCDCDF),
  onInverseSurface: Color(0xFF2E1F2C),
  inversePrimary: Color(0xFFA8336B),
  scrim: darkScrim,
  miniPlayerBackground: Color(0xFF3B2A3E),
  shadows: darkShadows,
);

final _skyLight = AppPalette(
  brightness: Brightness.light,
  surface: const Color(0xFFF6FAFD),
  surfaceContainer: const Color(0xFFE6F3FA),
  surfaceContainerHigh: const Color(0xFFD1EBF6),
  primary: const Color(0xFF19689B),
  onPrimary: const Color(0xFFFFFFFF),
  secondaryContainer: const Color(0xFFF6D4E3),
  onSecondaryContainer: const Color(0xFF6A2448),
  onSurface: const Color(0xFF12293A),
  onSurfaceVariant: const Color(0xFF4B6274),
  outlineVariant: const Color(0xFFB0DAEC),
  inverseSurface: const Color(0xFF163247),
  onInverseSurface: const Color(0xFFE6F3FA),
  inversePrimary: const Color(0xFF4CB4F0),
  scrim: const Color.fromRGBO(18, 41, 58, 0.38),
  miniPlayerBackground: const Color(0xFFFEFBBA),
  shadows: lightShadows(
    const Color.fromRGBO(30, 90, 140, 0.12),
    const Color.fromRGBO(30, 90, 140, 0.12),
  ),
);

const _skyDark = AppPalette(
  brightness: Brightness.dark,
  surface: Color(0xFF0E1922),
  surfaceContainer: Color(0xFF15232E),
  surfaceContainerHigh: Color(0xFF1C2E3B),
  primary: Color(0xFF7CC8F4),
  onPrimary: Color(0xFF06293F),
  secondaryContainer: Color(0xFF4A2538),
  onSecondaryContainer: Color(0xFFF6D4E3),
  onSurface: Color(0xFFE6F1F8),
  onSurfaceVariant: Color(0xFFA6BBCA),
  outlineVariant: Color(0xFF2E4556),
  inverseSurface: Color(0xFFD1EBF6),
  onInverseSurface: Color(0xFF12293A),
  inversePrimary: Color(0xFF19689B),
  scrim: darkScrim,
  miniPlayerBackground: Color(0xFF1E3446),
  shadows: darkShadows,
);

final _cloudLight = AppPalette(
  brightness: Brightness.light,
  surface: const Color(0xFFFFFBFB),
  surfaceContainer: const Color(0xFFFEF0F2),
  surfaceContainerHigh: const Color(0xFFFEE4E3),
  primary: const Color(0xFF456A9C),
  onPrimary: const Color(0xFFFFFFFF),
  secondaryContainer: const Color(0xFFD4E9FA),
  onSecondaryContainer: const Color(0xFF1F4266),
  onSurface: const Color(0xFF2B2633),
  onSurfaceVariant: const Color(0xFF635C6E),
  outlineVariant: const Color(0xFFE7D6E3),
  inverseSurface: const Color(0xFF34303F),
  onInverseSurface: const Color(0xFFFEF0F2),
  inversePrimary: const Color(0xFFD4E9FA),
  scrim: const Color.fromRGBO(43, 38, 51, 0.34),
  miniPlayerBackground: const Color(0xFFF4F4D0),
  shadows: lightShadows(
    const Color.fromRGBO(110, 90, 140, 0.10),
    const Color.fromRGBO(110, 90, 140, 0.10),
  ),
);

const _cloudDark = AppPalette(
  brightness: Brightness.dark,
  surface: Color(0xFF1A1921),
  surfaceContainer: Color(0xFF23212C),
  surfaceContainerHigh: Color(0xFF2C2937),
  primary: Color(0xFFBCD9F6),
  onPrimary: Color(0xFF1C3856),
  secondaryContainer: Color(0xFF3D3155),
  onSecondaryContainer: Color(0xFFF6E8FF),
  onSurface: Color(0xFFF4F0F7),
  onSurfaceVariant: Color(0xFFBEB7C7),
  outlineVariant: Color(0xFF464155),
  inverseSurface: Color(0xFFFEE4E3),
  onInverseSurface: Color(0xFF2B2633),
  inversePrimary: Color(0xFF456A9C),
  scrim: darkScrim,
  miniPlayerBackground: Color(0xFF2F2B3C),
  shadows: darkShadows,
);
