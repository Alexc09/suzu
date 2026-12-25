import 'package:flutter/widgets.dart';

import '../../core/theme/app_typography.dart';

TextStyle _style(
  String family,
  double size,
  double lineHeight,
  FontWeight weight, {
  bool isTabular = false,
  double letterSpacing = 0,
}) => TextStyle(
  fontFamily: family,
  fontFamilyFallback: AppFonts.displayFallback,
  fontSize: size,
  height: lineHeight / size,
  fontWeight: weight,
  letterSpacing: letterSpacing,
  fontFeatures: isTabular ? AppFonts.tabularFigures : null,
);

/// The trim page's text sizes (design tonal-trim.css) that the app's shared styles don't have.
abstract final class TrimText {
  /// `.tr-song-main b`: 650 17/1.3.
  static final TextStyle songTitle = _style(
    AppFonts.display,
    17,
    22.1,
    AppFontWeights.semiBoldPlus,
  );

  /// `.tr-bub`, `.tr-ph-t`: 600 12/16.
  static final TextStyle bubble = _style(AppFonts.body, 12, 16, FontWeight.w600, isTabular: true);

  /// `.tr-axis`: 12/16.
  static final TextStyle axis = _style(AppFonts.body, 12, 16, FontWeight.w400, isTabular: true);

  /// `.tr-times b`: 650 20/26.
  static final TextStyle time = _style(
    AppFonts.display,
    20,
    26,
    AppFontWeights.semiBoldPlus,
    isTabular: true,
  );

  /// `.tr-sub`: 600 14/20, +0.01 em.
  static final TextStyle heading = _style(
    AppFonts.body,
    14,
    20,
    FontWeight.w600,
    letterSpacing: 0.14,
  );

  /// `.tr-fine-l`: 600 14.
  static final TextStyle fineLabel = _style(AppFonts.body, 14, 20, FontWeight.w600);

  /// `.seg button` in the new look: 550 14.
  static final TextStyle step = _style(
    AppFonts.body,
    14,
    20,
    const FontWeight(550),
    isTabular: true,
  );

  /// `.irow-main b`: 500 15/21.
  static final TextStyle infoValue = _style(AppFonts.body, 15, 21, FontWeight.w500);
}
