import 'dart:ui';

/// The design's drawings of ♭ and ♯, and a ♮ in their style: 24 high, as heavy as the letters.
enum ChordSign {
  flat(10),
  natural(10),
  sharp(14);

  const ChordSign(this.width);

  final double width;
  static const double height = 24;

  /// Beside a sign, as a share of the text size (`.ch-sign { margin: 0 .05em }`).
  static const double gap = 0.05;

  /// [text] cut into signs and what is between them.
  static Iterable<String> partsOf(String text) =>
      RegExp('[♯♭♮]|[^♯♭♮]+').allMatches(text).map((match) => match[0]!);

  static ChordSign? of(String text) => switch (text) {
    '♯' => sharp,
    '♭' => flat,
    '♮' => natural,
    _ => null,
  };

  Path get path => switch (this) {
    sharp => _sharpPath,
    flat => _flatPath,
    natural => _naturalPath,
  };

  static final Path _sharpPath = Path()
    ..addRect(const Rect.fromLTRB(2.8, 3.6, 5.3, 24))
    ..addRect(const Rect.fromLTRB(8.7, 0, 11.2, 20.4))
    ..addPolygon(const [
      Offset(0.4, 8.4),
      Offset(13.6, 5.2),
      Offset(13.6, 9.2),
      Offset(0.4, 12.4),
    ], true)
    ..addPolygon(const [
      Offset(0.4, 15.8),
      Offset(13.6, 12.6),
      Offset(13.6, 16.6),
      Offset(0.4, 19.8),
    ], true);

  static final Path _naturalPath = Path()
    ..addRect(const Rect.fromLTRB(0.4, 0, 2.9, 17.6))
    ..addRect(const Rect.fromLTRB(7.1, 6.4, 9.6, 24))
    ..addPolygon(const [Offset(0.4, 8), Offset(9.6, 5.8), Offset(9.6, 9.8), Offset(0.4, 12)], true)
    ..addPolygon(const [
      Offset(0.4, 14.2),
      Offset(9.6, 12),
      Offset(9.6, 16),
      Offset(0.4, 18.2),
    ], true);

  static final Path _flatPath = Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(0.4, 0)
    ..relativeLineTo(2.8, 0)
    ..relativeLineTo(0, 11.4)
    ..relativeCubicTo(1.1, -1, 2.3, -1.5, 3.5, -1.5)
    ..relativeCubicTo(2.1, 0, 3.3, 1.4, 3.3, 3.4)
    ..relativeCubicTo(0, 3.9, -4, 6.6, -9.6, 10.7)
    ..close()
    ..moveTo(3.2, 14.9)
    ..relativeLineTo(0, 5.2)
    ..relativeCubicTo(2.5, -1.9, 3.9, -3.9, 3.9, -5.9)
    ..relativeCubicTo(0, -1.1, -0.5, -1.7, -1.4, -1.7)
    ..relativeCubicTo(-0.9, 0, -1.8, 0.8, -2.5, 2.4)
    ..close();
}
