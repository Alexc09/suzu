import 'package:flutter/material.dart';

/// Suzu's brand colours. They are the same in every theme: the icon is always white on Bright
/// orange, and the wordmark is always in the bell colour.
abstract final class BrandColors {
  /// Bright orange: the icon's background (and the Android icon's background layer).
  static const Color bell = Color(0xFFFF6200);

  /// The bell and its cord, on [bell].
  static const Color onBell = Color(0xFFFFFFFF);

  /// The wordmark on light pages: the bell colour made just dark enough for 3 : 1 on every light
  /// theme's page colour (it is large text).
  static const Color wordmarkOnLight = Color(0xFFE74B00);

  /// The wordmark on dark pages: the bell colour itself.
  static const Color wordmarkOnDark = bell;

  static Color wordmarkFor(Brightness brightness) =>
      brightness == Brightness.dark ? wordmarkOnDark : wordmarkOnLight;
}
