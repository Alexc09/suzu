import 'dart:typed_data';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/cover_hue.dart';
import 'package:music_player/core/theme/oklch.dart';

/// RGBA bytes of [count] pixels of [color].
Uint8List pixels(Color color, int count, {int alpha = 255}) {
  final bytes = Uint8List(count * 4);
  for (var i = 0; i < count; i++) {
    bytes[i * 4] = (color.r * 255).round();
    bytes[i * 4 + 1] = (color.g * 255).round();
    bytes[i * 4 + 2] = (color.b * 255).round();
    bytes[i * 4 + 3] = alpha;
  }
  return bytes;
}

Uint8List join(List<Uint8List> parts) => Uint8List.fromList([for (final part in parts) ...part]);

void main() {
  final green = oklch(0.6, 0.12, 150);
  final red = oklch(0.6, 0.15, 25);

  test('a plain coloured cover gives its own hue', () {
    expect(dominantHueOfRgba(pixels(green, 100)), closeTo(150, 1));
    expect(dominantHueOfRgba(pixels(red, 100)), closeTo(25, 1));
  });

  test('the colour that covers most of the cover wins', () {
    final hue = dominantHueOfRgba(join([pixels(green, 90), pixels(red, 10)]))!;
    expect((hue - 150).abs(), lessThan(20));
  });

  test('grey, black and white have no hue', () {
    expect(dominantHueOfRgba(pixels(const Color(0xFF808080), 50)), isNull);
    expect(dominantHueOfRgba(pixels(const Color(0xFF000000), 50)), isNull);
    expect(dominantHueOfRgba(pixels(const Color(0xFFFFFFFF), 50)), isNull);
    expect(dominantHueOfRgba(Uint8List(0)), isNull);
  });

  test('grey borders do not hide the colour inside', () {
    final hue = dominantHueOfRgba(join([pixels(const Color(0xFF202020), 80), pixels(green, 20)]));
    expect(hue, closeTo(150, 1));
  });

  test('see-through pixels are left out', () {
    final hue = dominantHueOfRgba(join([pixels(red, 100, alpha: 0), pixels(green, 5)]));
    expect(hue, closeTo(150, 1));
  });

  test('hues either side of 0 degrees average to red, not to 180', () {
    final hue = dominantHueOfRgba(
      join([pixels(oklch(0.6, 0.15, 350), 50), pixels(oklch(0.6, 0.15, 10), 50)]),
    )!;
    expect(hue < 10 || hue > 350, isTrue, reason: '$hue');
  });
}
