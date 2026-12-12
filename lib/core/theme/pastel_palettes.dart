import 'package:flutter/material.dart';

import 'app_palette.dart';
import 'brand_colors.dart';
import 'oklch.dart';

/// Every colour of the pastel themes (tonal-themes.css), in this one place. Words and buttons have a
/// deep shade, so they keep 4.5:1 on all the surfaces.
abstract final class PastelPalettes {
  /// Deeper than the Light theme's, because the pages are not nearly white.
  static final Color error = oklch(0.43, 0.16, 25);

  /// Pink page, aqua tiles and a butter mini player.
  static final candy = AppPalette(
    brightness: Brightness.light,
    isPastel: true,
    hue: 358,
    surface: const Color(0xFFFCDCDF),
    surfaceContainer: const Color(0xFFFACBD8),
    surfaceContainerHigh: const Color(0xFFF6BACD),
    primary: const Color(0xFF8E2459),
    onPrimary: const Color(0xFFFFFFFF),
    secondaryContainer: const Color(0xFFB0EFEF),
    onSecondaryContainer: const Color(0xFF0E4A4C),
    onSurface: const Color(0xFF2E1426),
    onSurfaceVariant: const Color(0xFF5E3A52),
    outlineVariant: const Color(0xFFD792AC),
    inverseSurface: const Color(0xFF3A2737),
    onInverseSurface: const Color(0xFFFFEFF4),
    inversePrimary: const Color(0xFFF498C2),
    miniPlayer: const Color(0xFFFEFFBF),
    scrim: const Color.fromRGBO(46, 20, 38, 0.38),
    shadows: lightShadows(
      const Color.fromRGBO(120, 40, 80, 0.16),
      const Color.fromRGBO(120, 40, 80, 0.16),
    ),
  );

  /// Light blue page, pink tiles and a lemon mini player.
  static final sky = AppPalette(
    brightness: Brightness.light,
    isPastel: true,
    hue: 236,
    surface: const Color(0xFFD1EBF6),
    surfaceContainer: const Color(0xFFBCE0F0),
    surfaceContainerHigh: const Color(0xFFA9D5EA),
    primary: const Color(0xFF0D5280),
    onPrimary: const Color(0xFFFFFFFF),
    secondaryContainer: const Color(0xFFF9D3E3),
    onSecondaryContainer: const Color(0xFF6A2448),
    onSurface: const Color(0xFF0C2231),
    onSurfaceVariant: const Color(0xFF36505F),
    outlineVariant: const Color(0xFF7FB4CD),
    inverseSurface: const Color(0xFF163247),
    onInverseSurface: const Color(0xFFE6F3FA),
    inversePrimary: const Color(0xFF7CC8F4),
    miniPlayer: const Color(0xFFFEFBBA),
    scrim: const Color.fromRGBO(12, 34, 49, 0.38),
    shadows: lightShadows(
      const Color.fromRGBO(20, 80, 120, 0.16),
      const Color.fromRGBO(20, 80, 120, 0.16),
    ),
  );

  /// Lavender page, blush cards, baby blue tiles and a cream mini player.
  static final cloud = AppPalette(
    brightness: Brightness.light,
    isPastel: true,
    hue: 300,
    surface: const Color(0xFFF1E4FD),
    surfaceContainer: const Color(0xFFFDDFE3),
    surfaceContainerHigh: const Color(0xFFE4D0F6),
    primary: const Color(0xFF335687),
    onPrimary: const Color(0xFFFFFFFF),
    secondaryContainer: const Color(0xFFCFE6FA),
    onSecondaryContainer: const Color(0xFF1F4266),
    onSurface: const Color(0xFF272033),
    onSurfaceVariant: const Color(0xFF544A64),
    outlineVariant: const Color(0xFFBFA5D2),
    inverseSurface: const Color(0xFF34303F),
    onInverseSurface: const Color(0xFFFEF0F2),
    inversePrimary: const Color(0xFFD4E9FA),
    miniPlayer: const Color(0xFFF4F4D0),
    scrim: const Color.fromRGBO(39, 32, 51, 0.36),
    shadows: lightShadows(
      const Color.fromRGBO(90, 60, 130, 0.14),
      const Color.fromRGBO(90, 60, 130, 0.14),
    ),
  );

  /// The colours of a cartoon fox: apricot page and cards, near-black tiles with orange icons, deep
  /// fox-orange buttons and the mini player in Bright orange, the bell colour.
  static final fox = AppPalette(
    brightness: Brightness.light,
    isPastel: true,
    hue: 45,
    surface: const Color(0xFFFFE8D4),
    surfaceContainer: const Color(0xFFFFDBBF),
    surfaceContainerHigh: const Color(0xFFFFCCA6),
    primary: const Color(0xFF983300),
    onPrimary: const Color(0xFFFFFFFF),
    secondaryContainer: const Color(0xFF2B1B14),
    onSecondaryContainer: const Color(0xFFFF8A47),
    onSurface: const Color(0xFF2A140A),
    onSurfaceVariant: const Color(0xFF683C26),
    outlineVariant: const Color(0xFFE39A6A),
    inverseSurface: const Color(0xFF2B1B14),
    onInverseSurface: const Color(0xFFFFF0E4),
    inversePrimary: const Color(0xFFFF8A47),
    miniPlayer: BrandColors.bell,
    scrim: const Color.fromRGBO(42, 20, 10, 0.4),
    shadows: lightShadows(
      const Color.fromRGBO(150, 60, 10, 0.16),
      const Color.fromRGBO(150, 60, 10, 0.16),
    ),
  );

  /// [pastel] with its main colour at [hue], the cover's: pages, cards, tiles, bars, menus and sheets
  /// stay as they are.
  static AppPalette withCoverHue(AppPalette pastel, double hue) => AppPalette(
    brightness: pastel.brightness,
    isPastel: pastel.isPastel,
    hue: hue,
    surface: pastel.surface,
    surfaceContainer: pastel.surfaceContainer,
    surfaceContainerHigh: pastel.surfaceContainerHigh,
    primary: oklch(0.4, 0.12, hue),
    onPrimary: oklch(0.99, 0.005, hue),
    secondaryContainer: pastel.secondaryContainer,
    onSecondaryContainer: pastel.onSecondaryContainer,
    onSurface: pastel.onSurface,
    onSurfaceVariant: pastel.onSurfaceVariant,
    outlineVariant: pastel.outlineVariant,
    inverseSurface: pastel.inverseSurface,
    onInverseSurface: pastel.onInverseSurface,
    inversePrimary: oklch(0.82, 0.1, hue),
    scrim: pastel.scrim,
    shadows: pastel.shadows,
    miniPlayer: pastel.miniPlayer,
  );

  /// The Now playing page of [pastel]: everything is at [hue], so a cover that clashes with the theme
  /// never meets the theme's pastels there.
  static AppPalette nowPlaying(AppPalette pastel, double hue) {
    final app = withCoverHue(pastel, hue);
    return AppPalette(
      brightness: app.brightness,
      isPastel: app.isPastel,
      hue: hue,
      surface: oklch(0.945, 0.035, hue),
      surfaceContainer: oklch(0.915, 0.045, hue),
      surfaceContainerHigh: oklch(0.885, 0.065, hue),
      primary: app.primary,
      onPrimary: app.onPrimary,
      secondaryContainer: oklch(0.86, 0.07, hue),
      onSecondaryContainer: oklch(0.24, 0.05, hue),
      onSurface: oklch(0.22, 0.03, hue),
      onSurfaceVariant: oklch(0.4, 0.03, hue),
      outlineVariant: oklch(0.72, 0.05, hue),
      inverseSurface: app.inverseSurface,
      onInverseSurface: app.onInverseSurface,
      inversePrimary: app.inversePrimary,
      scrim: app.scrim,
      shadows: app.shadows,
      miniPlayer: app.miniPlayer,
    );
  }
}
