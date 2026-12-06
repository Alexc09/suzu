import 'package:flutter/painting.dart';

import '../../core/theme/app_typography.dart';

/// Now playing's text sizes from the design (tonal-app.css `.np-*`, tonal-nowplaying.css) that
/// have no app-wide role yet.
abstract final class NowPlayingText {
  static TextStyle _style(
    String family,
    double size,
    double lineHeight,
    FontWeight weight, {
    double letterSpacing = 0,
  }) => TextStyle(
    fontFamily: family,
    fontFamilyFallback: AppFonts.cjkFallback,
    fontSize: size,
    height: lineHeight / size,
    fontWeight: weight,
    letterSpacing: letterSpacing,
  );

  /// `.np-title`: Figtree 700 24/30.
  static final TextStyle title = _style(AppFonts.display, 24, 30, FontWeight.w700);

  /// `.np-artist`: 15/21, weight 400.
  static final TextStyle artist = _style(AppFonts.body, 15, 21, FontWeight.w400);

  /// Minimal style: title 38/44, −0.015 em; artist 18/26.
  static final TextStyle minimalTitle = _style(
    AppFonts.display,
    38,
    44,
    FontWeight.w700,
    letterSpacing: -0.57,
  );
  static final TextStyle minimalArtist = _style(AppFonts.body, 18, 26, FontWeight.w400);

  /// Lyrics first: the title beside the 52 cover, 16/21.
  static final TextStyle dockTitle = _style(AppFonts.display, 16, 21, FontWeight.w700);

  /// `.np-from b`: the list name, Figtree 600 14/19.
  static final TextStyle listName = _style(AppFonts.display, 14, 19, FontWeight.w600);

  /// `.q-btn`: the quick action labels, 11 px weight 400.
  static final TextStyle quickLabel = _style(AppFonts.body, 11, 15, FontWeight.w400);

  /// The style picker's labels, `.stp-lb` 12/15.
  static final TextStyle pickerLabel = _style(AppFonts.body, 12, 15, FontWeight.w400);

  /// The Karaoke and Translation chips' labels, 13 px weight 400 (`.np-ltools .chip`).
  static final TextStyle chipLabel = _style(AppFonts.body, 13, 18, FontWeight.w400);

  /// Lyrics first: lyric lines 27/34 (`.player.st-lyrics.lyrmode .ll`).
  static final TextStyle largeLyricLine = _style(
    AppFonts.display,
    27,
    34,
    FontWeight.w700,
    letterSpacing: -0.135,
  );
}
