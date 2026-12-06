import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Color;

import 'oklch.dart';

/// A pixel less coloured than this (OKLCH chroma) is grey: it has no hue to speak of.
const double _minChroma = 0.04;

/// The hue (degrees, 0–360, OKLCH like the Tonal theme's) a cover is mostly made of, from its
/// pixels as straight RGBA bytes (4 per pixel). The hue of each coloured pixel counts as much as
/// its chroma, so a big plain area beats a few bright dots. Null when the cover has no colour
/// (grey, black or white, or no pixels): the theme then keeps the song's default cover hue.
double? dominantHueOfRgba(Uint8List rgba) {
  var x = 0.0;
  var y = 0.0;
  for (var i = 0; i + 3 < rgba.length; i += 4) {
    if (rgba[i + 3] < 128) continue;
    final colour = Color.fromARGB(255, rgba[i], rgba[i + 1], rgba[i + 2]);
    final (:chroma, :hue) = oklchChromaAndHue(colour);
    if (chroma < _minChroma) continue;
    final radians = hue * math.pi / 180;
    x += chroma * math.cos(radians);
    y += chroma * math.sin(radians);
  }
  if (x == 0 && y == 0) return null;
  final degrees = math.atan2(y, x) * 180 / math.pi;
  return degrees < 0 ? degrees + 360 : degrees;
}
