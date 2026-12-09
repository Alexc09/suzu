import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// The chords view's colours, mixed from the theme (tonal-chords.css `--ch-*`, `--key-*`).
@immutable
class ChordColors {
  const ChordColors._(this._scheme);

  factory ChordColors.of(BuildContext context) => ChordColors._(context.colors);

  final ColorScheme _scheme;

  Color _onMixed(double share) => Color.lerp(_scheme.surface, _scheme.onSurface, share)!;
  Color _onFaint(double opacity) => _scheme.onSurface.withValues(alpha: opacity);

  Color get text => _scheme.onSurface;
  Color get accent => _scheme.primary;

  /// Paler text that is still easy to read on the soft cover.
  Color get pale => _onMixed(0.8);

  /// A chord's name above the lyrics.
  Color get lyricName => Color.lerp(_scheme.onSurface, _scheme.primary, 0.7)!;
  Color get tile => _onFaint(0.07);

  /// The card of the chord playing now.
  Color get nowTile => _scheme.primary.withValues(alpha: 0.2);

  /// The table's boxes: every other chord, the rest of the chord playing now, no chord.
  Color get oddBeat => _onFaint(0.14);
  Color get beatOfChordNow => _scheme.primary.withValues(alpha: 0.22);
  Color get noChordBeatOutline => _onFaint(0.18);

  /// A name said again at the start of a row.
  Color get nameAgain => _onMixed(0.88);
  Color get block => _onFaint(0.11);
  Color get noChordOutline => _onFaint(0.24);
  Color get beatMark => _onFaint(0.42);
  Color get progressTrack => _onFaint(0.16);

  /// [isPale]: not the chord playing now.
  NeckColors neck({bool isPale = false}) => (
    fret: _onMixed(0.45),
    string: _onMixed(0.62),
    nut: _scheme.onSurface,
    dot: isPale ? pale : _scheme.primary,
    digit: isPale ? _scheme.surface : _scheme.onPrimary,
    softDot: _scheme.secondaryContainer,
    softOutline: isPale ? pale : _scheme.primary,
    softDigit: _scheme.onSecondaryContainer,
    pale: pale,
    mainOpen: _scheme.primary,
  );

  /// On the picked tile of the sheet, which is filled with the main colour.
  NeckColors get neckOnAccent {
    final line = Color.lerp(_scheme.primary, _scheme.onPrimary, 0.65)!;
    return (
      fret: line,
      string: line,
      nut: _scheme.onPrimary,
      dot: _scheme.onPrimary,
      digit: _scheme.primary,
      softDot: _scheme.primary,
      softOutline: _scheme.onPrimary,
      softDigit: _scheme.onPrimary,
      pale: _scheme.onPrimary,
      mainOpen: _scheme.onPrimary,
    );
  }

  /// White keys stay light and black keys dark in the dark theme too.
  KeyColors get keys {
    final on = _scheme.onSurface;
    final surface = _scheme.surface;
    final isDark = _scheme.brightness == Brightness.dark;
    final white = isDark ? _onMixed(0.85) : surface;
    final black = isDark ? surface : on;
    return (
      white: white,
      black: black,
      whiteOutline: Color.lerp(white, black, 0.6)!,
      root: isDark ? _scheme.inversePrimary : _scheme.primary,
      rootInk: isDark ? on : _scheme.onPrimary,
      note: isDark
          ? Color.lerp(on, _scheme.inversePrimary, 0.45)!
          : Color.lerp(surface, _scheme.primary, 0.42)!,
      noteInk: isDark ? surface : on,
    );
  }
}

typedef NeckColors = ({
  Color fret,
  Color string,
  Color nut,
  Color dot,
  Color digit,
  Color softDot,
  Color softOutline,
  Color softDigit,
  Color pale,
  Color mainOpen,
});

typedef KeyColors = ({
  Color white,
  Color black,
  Color whiteOutline,
  Color root,
  Color rootInk,
  Color note,
  Color noteInk,
});
