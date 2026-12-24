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

double _decodeSrgb(double encoded) =>
    encoded <= 0.04045 ? encoded / 12.92 : math.pow((encoded + 0.055) / 1.055, 2.4).toDouble();

double _encodeSrgb(double linear) {
  final clipped = linear.clamp(0.0, 1.0);
  final encoded = clipped <= 0.0031308
      ? 12.92 * clipped
      : 1.055 * math.pow(clipped, 1 / 2.4) - 0.055;
  return encoded.clamp(0.0, 1.0);
}

/// The OKLCH hue (degrees, 0–360) of [color]: the inverse of `oklch()` (Björn Ottosson's
/// OKLab reference).
double oklchHueOf(Color color) => oklchChromaAndHue(color).hue;

/// The OKLCH chroma (about 0–0.4; 0 is grey) and hue (degrees, 0–360) of [color].
({double chroma, double hue}) oklchChromaAndHue(Color color) {
  final red = _decodeSrgb(color.r);
  final green = _decodeSrgb(color.g);
  final blue = _decodeSrgb(color.b);
  final l = _cubeRoot(0.4122214708 * red + 0.5363325363 * green + 0.0514459929 * blue);
  final m = _cubeRoot(0.2119034982 * red + 0.6806995451 * green + 0.1073969566 * blue);
  final s = _cubeRoot(0.0883024619 * red + 0.2817188376 * green + 0.6299787005 * blue);
  final a = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s;
  final b = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s;
  final degrees = math.atan2(b, a) * 180 / math.pi;
  return (chroma: math.sqrt(a * a + b * b), hue: degrees < 0 ? degrees + 360 : degrees);
}

double _cubeRoot(double value) =>
    value < 0 ? -math.pow(-value, 1 / 3).toDouble() : math.pow(value, 1 / 3).toDouble();

/// CSS `color-mix(in oklch, [a] [share], [b])` for opaque colours: lightness, chroma and hue are
/// mixed apart, the hue the short way round. A grey has no hue and takes the other colour's.
Color mixOklch(Color a, Color b, double share) {
  const greyBelowChroma = 0.002;
  final first = oklchChromaAndHue(a);
  final second = oklchChromaAndHue(b);
  final firstHue = first.chroma < greyBelowChroma ? second.hue : first.hue;
  final secondHue = second.chroma < greyBelowChroma ? firstHue : second.hue;
  final turn = (firstHue - secondHue + 540) % 360 - 180;
  return oklch(
    _oklabLightness(a) * share + _oklabLightness(b) * (1 - share),
    first.chroma * share + second.chroma * (1 - share),
    secondHue + turn * share,
  );
}

/// The OKLCH lightness (0–1) of [color].
double oklchLightnessOf(Color color) => _oklabLightness(color);

/// CSS `color-mix(in oklab, [a] [share], [b])` for opaque colours: a straight line between the two,
/// so opposite hues meet in grey instead of going round the colour wheel.
Color mixOklab(Color a, Color b, double share) {
  final first = oklchChromaAndHue(a);
  final second = oklchChromaAndHue(b);
  double mix(double one, double other) => one * share + other * (1 - share);
  double radians(double degrees) => degrees * math.pi / 180;
  final green = mix(
    first.chroma * math.cos(radians(first.hue)),
    second.chroma * math.cos(radians(second.hue)),
  );
  final blue = mix(
    first.chroma * math.sin(radians(first.hue)),
    second.chroma * math.sin(radians(second.hue)),
  );
  return oklch(
    mix(_oklabLightness(a), _oklabLightness(b)),
    math.sqrt(green * green + blue * blue),
    math.atan2(blue, green) * 180 / math.pi,
  );
}

double _oklabLightness(Color color) {
  final red = _decodeSrgb(color.r);
  final green = _decodeSrgb(color.g);
  final blue = _decodeSrgb(color.b);
  final l = _cubeRoot(0.4122214708 * red + 0.5363325363 * green + 0.0514459929 * blue);
  final m = _cubeRoot(0.2119034982 * red + 0.6806995451 * green + 0.1073969566 * blue);
  final s = _cubeRoot(0.0883024619 * red + 0.2817188376 * green + 0.6299787005 * blue);
  return 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s;
}
