import 'package:flutter/material.dart';

/// The Blurred cover style's colours (design `.player.st-blur`): light text and controls over a
/// dark, blurred copy of the cover.
abstract final class BlurredCoverColors {
  /// Under the blur, before the cover has loaded (`oklch(0.2 0.02 h)`).
  static const Color base = Color(0xFF24272C);
  static const Color onSurface = Color(0xFFFAFAFA);

  /// `--muted`: oklch(0.9 …) at 82 %.
  static const Color onSurfaceVariant = Color(0xD1E2E2E6);

  /// `--outline`: white at 42 %.
  static const Color outline = Color(0x6BFFFFFF);

  /// `--sc`: white at 13 %; `--sch`: white at 20 %; `--sec`: white at 20 %.
  static const Color surfaceContainer = Color(0x21FFFFFF);
  static const Color surfaceContainerHighest = Color(0x33FFFFFF);
  static const Color secondaryContainer = Color(0x33FFFFFF);
  static const Color onSecondaryContainer = Color(0xFFFCFCFC);

  /// `--primary` light, `--on-primary` dark.
  static const Color primary = Color(0xFFF0F0F6);
  static const Color onPrimary = Color(0xFF2B2D3A);

  /// The scrim over the blur: 42 %, 50 %, 72 % dark from top to bottom.
  static const List<Color> scrim = [Color(0x6B111317), Color(0x80111317), Color(0xB80E1014)];
  static const List<double> scrimStops = [0, 0.45, 1];

  /// `filter: blur(56px)`: a Gaussian sigma of about half the CSS radius.
  static const double blurSigma = 28;

  /// The blurred cover reaches 20 % past each edge (`inset: -20%`).
  static const double overscan = 0.2;

  /// The page's theme for this style.
  static ThemeData theme(ThemeData base) => base.copyWith(
    colorScheme: base.colorScheme.copyWith(
      brightness: Brightness.dark,
      onSurface: onSurface,
      onSurfaceVariant: onSurfaceVariant,
      outline: outline,
      outlineVariant: outline,
      surfaceContainer: surfaceContainer,
      surfaceContainerHigh: surfaceContainerHighest,
      surfaceContainerHighest: surfaceContainerHighest,
      secondaryContainer: secondaryContainer,
      onSecondaryContainer: onSecondaryContainer,
      primary: primary,
      onPrimary: onPrimary,
    ),
    scaffoldBackgroundColor: Colors.transparent,
    // The app's outlined buttons take their text and border from the base theme, so "Song info"
    // stayed dark grey on the blur (design review C02); here they follow `--on` and `--outline`.
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: (base.outlinedButtonTheme.style ?? const ButtonStyle()).copyWith(
        foregroundColor: const WidgetStatePropertyAll(onSurface),
        side: const WidgetStatePropertyAll(BorderSide(color: outline)),
      ),
    ),
  );
}
