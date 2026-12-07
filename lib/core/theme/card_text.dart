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

TextStyle _body(double size, double lineHeight, FontWeight weight) => TextStyle(
  fontFamily: AppFonts.body,
  fontFamilyFallback: AppFonts.cjkFallback,
  fontSize: size,
  height: lineHeight / size,
  fontWeight: weight,
);

/// The Listening cards on Your stats (tonal-stats.css).
abstract final class StatsCardText {
  /// `.tst-eyebrow`: Figtree 600 15/20.
  static final TextStyle name = _display(15, 20, FontWeight.w600);

  /// `.tst-ct`: Figtree 800 44/1.08, −0.025 em.
  static final TextStyle bigNumber = _display(44, 47.52, FontWeight.w800, letterSpacing: -1.1);

  /// `.tst-ct small`: 500 15/20.
  static final TextStyle underNumber = _body(15, 20, FontWeight.w500);

  /// `.tst-card.pic .tst-ct`: Figtree 800 25/30, −0.01 em.
  static final TextStyle pictureTitle = _display(25, 30, FontWeight.w800, letterSpacing: -0.25);

  /// `.tst-say`: Figtree 600 18/24.
  static final TextStyle sentence = _display(18, 24, FontWeight.w600);

  /// `.tst-axis text`, `.tst-cap`: 500 12; the tallest column's is 700.
  static final TextStyle chartLabel = _body(
    12,
    14,
    FontWeight.w500,
  ).copyWith(fontFeatures: AppFonts.tabularFigures);
  static final TextStyle chartPeakLabel = chartLabel.copyWith(fontWeight: FontWeight.w700);
}
