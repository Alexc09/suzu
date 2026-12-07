import 'package:flutter/painting.dart';

import 'app_typography.dart';

TextStyle _display(double size, double lineHeight, FontWeight weight, {double letterSpacing = 0}) =>
    TextStyle(
      fontFamily: AppFonts.display,
      fontFamilyFallback: AppFonts.cjkFallback,
      fontSize: size,
      height: lineHeight / size,
      fontWeight: weight,
      letterSpacing: letterSpacing,
    );

/// Home's "Recently played" cards (tonal-recent.css).
abstract final class RecentRowText {
  /// `.rc-t`: Figtree 650 16/20.
  static final TextStyle title = _display(16, 20, AppFontWeights.semiBoldPlus);
}
