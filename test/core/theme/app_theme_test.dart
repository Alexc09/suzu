import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_color_theme.dart';
import 'package:music_player/core/theme/app_colors.dart';
import 'package:music_player/core/theme/app_motion.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/theme/app_typography.dart';

void main() {
  for (final colorTheme in AppColorTheme.values) {
    for (final brightness in Brightness.values) {
      test('${colorTheme.name} ${brightness.name}: Material roles come from the palette', () {
        final palette = colorTheme.palette(brightness);
        final theme = buildAppTheme(colorTheme, brightness);
        final scheme = theme.colorScheme;
        expect(scheme.brightness, brightness);
        expect(scheme.surface, palette.surface);
        expect(scheme.surfaceContainer, palette.surfaceContainer);
        expect(scheme.surfaceContainerHigh, palette.surfaceContainerHigh);
        expect(scheme.primary, palette.primary);
        expect(scheme.onPrimary, palette.onPrimary);
        expect(scheme.secondaryContainer, palette.secondaryContainer);
        expect(scheme.onSecondaryContainer, palette.onSecondaryContainer);
        expect(scheme.onSurface, palette.onSurface);
        expect(scheme.onSurfaceVariant, palette.onSurfaceVariant);
        expect(scheme.outlineVariant, palette.outlineVariant);
        expect(scheme.inverseSurface, palette.inverseSurface);
        expect(scheme.onInverseSurface, palette.onInverseSurface);
        expect(scheme.inversePrimary, palette.inversePrimary);
        expect(scheme.scrim, palette.scrim);
        expect(theme.extension<AppColors>()!.miniPlayerBackground, palette.miniPlayerBackground);
        expect(theme.extension<AppTextStyles>(), isNotNull);
      });
    }
  }

  test('fixed themes use their own mini player colour; Tonal uses surfaceContainerHigh', () {
    expect(
      AppColorTheme.candy.palette(Brightness.light).miniPlayerBackground,
      const Color(0xFFFEFFBF),
    );
    expect(
      AppColorTheme.sky.palette(Brightness.dark).miniPlayerBackground,
      const Color(0xFF1E3446),
    );
    final tonal = AppColorTheme.tonal.palette(Brightness.light);
    expect(tonal.miniPlayerBackground, tonal.surfaceContainerHigh);
  });

  test('only Tonal follows the cover hue', () {
    expect(AppColorTheme.values.where((t) => t.followsCover), [AppColorTheme.tonal]);
    expect(
      AppColorTheme.candy.palette(Brightness.light, tonalHue: 30),
      AppColorTheme.candy.palette(Brightness.light, tonalHue: 250),
    );
  });

  test('type scale uses the bundled families and the spec sizes', () {
    final text = buildAppTextTheme();
    expect(text.displaySmall!.fontFamily, AppFonts.display);
    expect(text.displaySmall!.fontSize, 34);
    expect(text.displaySmall!.fontWeight, FontWeight.w700);
    expect(text.bodyLarge!.fontFamily, AppFonts.body);
    expect(text.bodyLarge!.fontSize, 15);
    expect(text.bodyLarge!.fontSize! * text.bodyLarge!.height!, closeTo(20, 0.001));
    expect(text.titleSmall!.fontWeight, const FontWeight(650));
  });

  test('springs settle at 1 and the bouncy one overshoots like the spec says', () {
    for (final spring in [AppMotion.bouncy, AppMotion.standard, AppMotion.soft, AppMotion.flight]) {
      expect(spring.curve.transform(1), 1);
      expect(spring.curve.transform(0), 0);
    }
    var peak = 0.0;
    for (var i = 1; i < 100; i++) {
      final value = AppMotion.bouncy.curve.transform(i / 100);
      if (value > peak) peak = value;
    }
    // Spec §1.7: Bouncy overshoots about 8%.
    expect(peak, inInclusiveRange(1.06, 1.10));
    // Spec §1.7: Bouncy damping (Flutter) 28.3.
    expect(AppMotion.bouncy.description.damping, closeTo(28.3, 0.1));
  });

  test('AMOLED black: pure black page, primary-tinted near-black cards, dark colours kept', () {
    for (final colorTheme in AppColorTheme.values) {
      final dark = colorTheme.palette(Brightness.dark);
      final theme = buildAppTheme(colorTheme, Brightness.dark, isAmoledBlack: true);
      expect(theme.scaffoldBackgroundColor, const Color(0xFF000000));
      expect(theme.colorScheme.primary, dark.primary);
      final card = theme.colorScheme.surfaceContainer;
      expect(card, isNot(const Color(0xFF000000)));
      expect(card.computeLuminance(), lessThan(dark.surface.computeLuminance()));
    }
    // Light ignores it.
    expect(
      buildAppTheme(AppColorTheme.tonal, Brightness.light, isAmoledBlack: true).scaffoldBackgroundColor,
      buildAppTheme(AppColorTheme.tonal, Brightness.light).scaffoldBackgroundColor,
    );
  });
}
