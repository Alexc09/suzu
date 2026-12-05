import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_palette.dart';
import 'package:music_player/core/theme/oklch.dart';

String _hex(Color color) =>
    '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

int _maxChannelDistance(Color a, Color b) {
  int channel(Color c, int shift) => (c.toARGB32() >> shift) & 0xFF;
  return [
    16,
    8,
    0,
  ].map((shift) => (channel(a, shift) - channel(b, shift)).abs()).reduce((x, y) => x > y ? x : y);
}

void main() {
  // Hex values at hue 250 from the spec's §1.1 table (converted by the spec writer's script).
  const lightAt250 = <String, String>{
    'surface': '#F6FBFF',
    'surfaceContainer': '#E7F1FC',
    'surfaceContainerHigh': '#DCEAF8',
    'primary': '#065DA0',
    'onPrimary': '#F9FCFF',
    'secondaryContainer': '#C5DEF8',
    'onSecondaryContainer': '#0A2036',
    'onSurface': '#141B24',
    'onSurfaceVariant': '#4D5660',
    'outlineVariant': '#B4BFCA',
    'inverseSurface': '#262F38',
    'onInverseSurface': '#EAEFF5',
    'inversePrimary': '#92C9FF',
  };
  const darkAt250 = <String, String>{
    'surface': '#0B1015',
    'surfaceContainer': '#141B23',
    'surfaceContainerHigh': '#1C252E',
    'primary': '#92C9FF',
    'onPrimary': '#06233D',
    'secondaryContainer': '#21374E',
    'onSecondaryContainer': '#D6E7F8',
    'onSurface': '#E3E8EE',
    'onSurfaceVariant': '#9BA6B1',
    'outlineVariant': '#404952',
    'inverseSurface': '#D7DFE8',
    'onInverseSurface': '#141B24',
    'inversePrimary': '#065DA0',
  };

  Map<String, Color> roles(AppPalette p) => {
    'surface': p.surface,
    'surfaceContainer': p.surfaceContainer,
    'surfaceContainerHigh': p.surfaceContainerHigh,
    'primary': p.primary,
    'onPrimary': p.onPrimary,
    'secondaryContainer': p.secondaryContainer,
    'onSecondaryContainer': p.onSecondaryContainer,
    'onSurface': p.onSurface,
    'onSurfaceVariant': p.onSurfaceVariant,
    'outlineVariant': p.outlineVariant,
    'inverseSurface': p.inverseSurface,
    'onInverseSurface': p.onInverseSurface,
    'inversePrimary': p.inversePrimary,
  };

  for (final (name, palette, expected) in [
    ('light', TonalPalette.light(), lightAt250),
    ('dark', TonalPalette.dark(), darkAt250),
  ]) {
    test('Tonal $name at hue 250 matches the spec hex table within 1 per channel', () {
      final actual = roles(palette);
      expect(actual.keys, unorderedEquals(expected.keys));
      for (final role in expected.keys) {
        final want = Color(int.parse('FF${expected[role]!.substring(1)}', radix: 16));
        expect(
          _maxChannelDistance(actual[role]!, want),
          lessThanOrEqualTo(1),
          reason: '$role: got ${_hex(actual[role]!)}, spec says ${expected[role]}',
        );
      }
    });
  }

  test('white and black map to themselves', () {
    expect(_hex(oklch(1, 0, 0)), '#FFFFFF');
    expect(_hex(oklch(0, 0, 0)), '#000000');
  });

  test('the hue changes the colour, so the theme follows the cover', () {
    expect(TonalPalette.light(30).primary, isNot(TonalPalette.light(250).primary));
  });

  test('mixing with black scales OKLCH lightness and chroma, as CSS color-mix does', () {
    for (final hue in [30.0, 140.0, 250.0]) {
      final mixed = mixWithBlack(oklch(0.82, 0.10, hue), 0.15);
      final expected = oklch(0.82 * 0.15, 0.10 * 0.15, hue);
      expect(_hex(mixed), _hex(expected), reason: 'hue $hue');
    }
    expect(_hex(mixWithBlack(oklch(0.5, 0.1, 30), 0)), '#000000');
  });
}
