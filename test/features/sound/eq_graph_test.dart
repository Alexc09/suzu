import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_color_theme.dart';
import 'package:music_player/features/sound/eq_curve_geometry.dart';
import 'package:music_player/features/sound/sound_styles.dart';

void main() {
  test('the plot leaves 34 at the left for the dB words and 10 at the right', () {
    const geometry = EqCurveGeometry(Size(304, EqCurveGeometry.simpleHeight));
    expect(geometry.plotRect, const Rect.fromLTRB(34, 10, 294, 170));
    expect(geometry.xOf(20), 34);
    expect(geometry.xOf(20000), closeTo(294, 1e-9));
    expect(geometry.yOf(0), 90);
    expect(geometry.frequencyAt(geometry.xOf(1000)), closeTo(1000, 1e-6));
    expect(geometry.frequencyAt(0), 20, reason: 'left of the plot is its first frequency');
  });

  test('Tonal turns the line a little per output; Candy, Sky and Cloud keep their primary', () {
    for (final brightness in Brightness.values) {
      for (final theme in AppColorTheme.values) {
        final primary = theme.palette(brightness).primary;
        final plain = SoundAccent.lineColor(primary, brightness, 0);
        final shifted = SoundAccent.lineColor(primary, brightness, 40);
        if (theme.followsCover) {
          expect(shifted, isNot(plain));
        } else {
          expect([plain, shifted], everyElement(primary), reason: theme.name);
        }
      }
    }
  });
}
