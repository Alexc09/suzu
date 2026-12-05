import 'dart:math' as math;
import 'dart:ui' show Color;

/// Converts an OKLCH colour (the design's colour space, spec §1.1) to an sRGB [Color].
///
/// [lightness] is 0–1, [chroma] about 0–0.4, [hueDegrees] 0–360. Colours outside sRGB are
/// clipped per channel, which is what Chrome does for the prototype's `oklch()` values, so the
/// app matches the design at every hue. Maths: Björn Ottosson's OKLab reference.
Color oklch(double lightness, double chroma, double hueDegrees, [double opacity = 1]) {
  final hueRadians = hueDegrees * math.pi / 180;
  final a = chroma * math.cos(hueRadians);
  final b = chroma * math.sin(hueRadians);

  final lCubeRoot = lightness + 0.3963377774 * a + 0.2158037573 * b;
  final mCubeRoot = lightness - 0.1055613458 * a - 0.0638541728 * b;
  final sCubeRoot = lightness - 0.0894841775 * a - 1.2914855480 * b;
  final l = lCubeRoot * lCubeRoot * lCubeRoot;
  final m = mCubeRoot * mCubeRoot * mCubeRoot;
  final s = sCubeRoot * sCubeRoot * sCubeRoot;

  final linearRed = 4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s;
  final linearGreen = -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s;
  final linearBlue = -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s;

  return Color.from(
    alpha: opacity.clamp(0, 1),
    red: _encodeSrgb(linearRed),
    green: _encodeSrgb(linearGreen),
    blue: _encodeSrgb(linearBlue),
  );
}

/// CSS `color-mix(in oklch, [color] [share], black)`: black has no hue, so the mix keeps
/// [color]'s hue and scales its lightness and chroma by [share]. In OKLab that scales the
/// cone responses' cube roots, so linear sRGB scales by [share]³.
Color mixWithBlack(Color color, double share) {
  final linearScale = share * share * share;
  return Color.from(
    alpha: color.a,
    red: _encodeSrgb(_decodeSrgb(color.r) * linearScale),
    green: _encodeSrgb(_decodeSrgb(color.g) * linearScale),
    blue: _encodeSrgb(_decodeSrgb(color.b) * linearScale),
  );
}

double _decodeSrgb(double encoded) => encoded <= 0.04045
    ? encoded / 12.92
    : math.pow((encoded + 0.055) / 1.055, 2.4).toDouble();

double _encodeSrgb(double linear) {
  final clipped = linear.clamp(0.0, 1.0);
  final encoded = clipped <= 0.0031308
      ? 12.92 * clipped
      : 1.055 * math.pow(clipped, 1 / 2.4) - 0.055;
  return encoded.clamp(0.0, 1.0);
}
