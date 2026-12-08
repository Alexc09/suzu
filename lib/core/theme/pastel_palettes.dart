import 'package:flutter/material.dart';

import 'app_palette.dart';
import 'oklch.dart';

/// Every colour of the pastel themes, in this one place: pages, cards and bars are clearly tinted, and every text colour keeps 4.5:1 on
/// all three surfaces.
abstract final class PastelPalettes {
  /// Error text and buttons: darker than the Light theme's, for 4.5:1 on the tinted surfaces.
  static const Color error = Color(0xFFAD1F1E);

  /// Pink with aqua.
  static final candy = AppPalette(
    brightness: Brightness.light,
    isPastel: true,
    surface: const Color(0xFFFFE4EE),
    surfaceContainer: const Color(0xFFFED6E4),
    surfaceContainerHigh: const Color(0xFFFCC9DB),
    primary: const Color(0xFF9C2A62),
    onPrimary: const Color(0xFFFFFFFF),
    secondaryContainer: const Color(0xFFB0EFEF),
    onSecondaryContainer: const Color(0xFF0E4A4C),
    onSurface: const Color(0xFF2E1F2C),
    onSurfaceVariant: const Color(0xFF5F4A5C),
    outlineVariant: const Color(0xFFE3ACC0),
    inverseSurface: const Color(0xFF3A2737),
    onInverseSurface: const Color(0xFFFFEFF4),
    inversePrimary: const Color(0xFFF498C2),
    scrim: const Color.fromRGBO(46, 31, 44, 0.38),
    shadows: lightShadows(
      const Color.fromRGBO(120, 50, 90, 0.12),
      const Color.fromRGBO(120, 50, 90, 0.12),
    ),
  );

  /// Blue with pink.
  static final sky = AppPalette(
    brightness: Brightness.light,
    isPastel: true,
    surface: const Color(0xFFD9F1FF),
    surfaceContainer: const Color(0xFFC4E9FE),
    surfaceContainerHigh: const Color(0xFFB1E1FB),
    primary: const Color(0xFF125B8A),
    onPrimary: const Color(0xFFFFFFFF),
    secondaryContainer: const Color(0xFFF6D4E3),
    onSecondaryContainer: const Color(0xFF6A2448),
    onSurface: const Color(0xFF12293A),
    onSurfaceVariant: const Color(0xFF3F5668),
    outlineVariant: const Color(0xFF90C6E3),
    inverseSurface: const Color(0xFF163247),
    onInverseSurface: const Color(0xFFE6F3FA),
    inversePrimary: const Color(0xFF4CB4F0),
    scrim: const Color.fromRGBO(18, 41, 58, 0.38),
    shadows: lightShadows(
      const Color.fromRGBO(30, 90, 140, 0.12),
      const Color.fromRGBO(30, 90, 140, 0.12),
    ),
  );

  /// Lavender with baby blue.
  static final cloud = AppPalette(
    brightness: Brightness.light,
    isPastel: true,
    surface: const Color(0xFFF0E8FF),
    surfaceContainer: const Color(0xFFE7DCFF),
    surfaceContainerHigh: const Color(0xFFDFD1FD),
    primary: const Color(0xFF385A8B),
    onPrimary: const Color(0xFFFFFFFF),
    secondaryContainer: const Color(0xFFD4E9FA),
    onSecondaryContainer: const Color(0xFF1F4266),
    onSurface: const Color(0xFF2B2633),
    onSurfaceVariant: const Color(0xFF575063),
    outlineVariant: const Color(0xFFC4B4E5),
    inverseSurface: const Color(0xFF34303F),
    onInverseSurface: const Color(0xFFFEF0F2),
    inversePrimary: const Color(0xFFD4E9FA),
    scrim: const Color.fromRGBO(43, 38, 51, 0.34),
    shadows: lightShadows(
      const Color.fromRGBO(110, 90, 140, 0.10),
      const Color.fromRGBO(110, 90, 140, 0.10),
    ),
  );

  /// [pastel] with its main colour, tonal buttons and highlights at [hue]; pages, cards, bars and
  /// text stay as they are. The main colour is darker than the Light theme's, so it keeps 4.5:1 on
  /// the tinted surfaces at every hue.
  static AppPalette withAccentHue(AppPalette pastel, double hue) => AppPalette(
    brightness: pastel.brightness,
    isPastel: pastel.isPastel,
    surface: pastel.surface,
    surfaceContainer: pastel.surfaceContainer,
    surfaceContainerHigh: pastel.surfaceContainerHigh,
    primary: oklch(0.43, 0.13, hue),
    onPrimary: oklch(0.99, 0.005, hue),
    secondaryContainer: oklch(0.84, 0.075, hue),
    onSecondaryContainer: oklch(0.24, 0.05, hue),
    onSurface: pastel.onSurface,
    onSurfaceVariant: pastel.onSurfaceVariant,
    outlineVariant: pastel.outlineVariant,
    inverseSurface: pastel.inverseSurface,
    onInverseSurface: pastel.onInverseSurface,
    inversePrimary: oklch(0.82, 0.10, hue),
    scrim: pastel.scrim,
    shadows: pastel.shadows,
  );
}
