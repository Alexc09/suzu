import 'package:flutter/material.dart';

/// Suzu's brand colours. They are the same in every theme: the icon is always a Bright orange bell
/// on white, and the wordmark is always in the bell colour.
abstract final class BrandColors {
  /// Bright orange: the icon's bell and cord.
  static const Color bell = Color(0xFFFF6200);

  /// White: the icon's background (and the Android icon's background layer), seen through the
  /// band and slit cut out of the bell.
  static const Color iconBackground = Color(0xFFFFFFFF);

  /// The wordmark on light pages: the bell colour made just dark enough for 3 : 1 on every light
  /// theme's page colour (it is large text).
  static const Color wordmarkOnLight = Color(0xFFE74B00);

  /// The wordmark on dark pages: the bell colour itself.
  static const Color wordmarkOnDark = bell;

  static Color wordmarkFor(Brightness brightness) =>
      brightness == Brightness.dark ? wordmarkOnDark : wordmarkOnLight;
}
