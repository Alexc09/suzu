import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/core/theme/app_colors.dart';
import 'package:music_player/core/theme/app_motion.dart';
import 'package:music_player/core/theme/app_palette.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/theme/app_typography.dart';
import 'package:music_player/core/theme/oklch.dart';

void main() {
  for (final choice in AppThemeChoice.values) {
    for (final brightness in Brightness.values) {
      test('${choice.name} ${brightness.name}: Material roles come from the palette', () {
        final palette = choice.palette(brightness);
        final theme = buildAppTheme(choice, brightness);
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
        expect(theme.extension<AppColors>()!.divider, palette.divider);
        expect(theme.extension<AppTextStyles>(), isNotNull);
      });
    }
  }

  const pastels = [AppThemeChoice.candy, AppThemeChoice.sky, AppThemeChoice.cloud];

  test('without a cover hue every theme has its own colours', () {
    for (final choice in AppThemeChoice.values.where((choice) => !pastels.contains(choice))) {
      expect(
        choice.palette(Brightness.light),
        AppThemeChoice.light.palette(Brightness.light, coverHue: tonalDefaultHue),
      );
    }
    expect({for (final pastel in pastels) pastel.palette(Brightness.light).surface}, hasLength(3));
  });

  test('a pastel theme keeps its surfaces and text; its main colour follows the cover', () {
    for (final pastel in pastels) {
      final own = pastel.palette(Brightness.light);
      final green = pastel.palette(Brightness.light, coverHue: 150);
      for (final (read, name) in <(Color Function(AppPalette), String)>[
        ((palette) => palette.surface, 'surface'),
        ((palette) => palette.surfaceContainer, 'surfaceContainer'),
        ((palette) => palette.surfaceContainerHigh, 'surfaceContainerHigh'),
        ((palette) => palette.onSurface, 'onSurface'),
        ((palette) => palette.onSurfaceVariant, 'onSurfaceVariant'),
      ]) {
        expect(read(green), read(own), reason: '${pastel.name} $name');
      }
      expect(oklchHueOf(green.primary), closeTo(150, 5));
      expect(oklchHueOf(green.secondaryContainer), closeTo(150, 5));
    }
  });

  test('pastel themes are light also while the phone is dark', () {
    for (final pastel in pastels) {
      expect(pastel.themeMode, ThemeMode.light);
    }
  });

  test('pastel pages, cards and bars are clearly tinted', () {
    for (final pastel in pastels) {
      final colors = buildAppTheme(pastel, Brightness.light).colorScheme;
      final surfaces = [colors.surface, colors.surfaceContainer, colors.surfaceContainerHigh];
      for (final surface in surfaces) {
        // The Light theme's page has 0.008.
        expect(oklchChromaAndHue(surface).chroma, greaterThan(0.025), reason: pastel.name);
      }
    }
  });

  test('pastel text keeps 4.5:1 on every surface, with its own colours and any cover hue', () {
    double contrast(Color a, Color b) {
      final lights = [a.computeLuminance(), b.computeLuminance()]..sort();
      return (lights.last + 0.05) / (lights.first + 0.05);
    }

    for (final pastel in pastels) {
      for (final hue in [null, for (var hue = 0.0; hue < 360; hue += 10) hue]) {
        final colors = buildAppTheme(pastel, Brightness.light, coverHue: hue).colorScheme;
        for (final (text, background) in [
          for (final surface in [
            colors.surface,
            colors.surfaceContainer,
            colors.surfaceContainerHigh,
          ]) ...[
            (colors.onSurface, surface),
            (colors.onSurfaceVariant, surface),
            (colors.primary, surface),
            (colors.error, surface),
          ],
          (colors.onPrimary, colors.primary),
          (colors.onSecondaryContainer, colors.secondaryContainer),
          (colors.onInverseSurface, colors.inverseSurface),
          (colors.inversePrimary, colors.inverseSurface),
        ]) {
          expect(
            contrast(text, background),
            greaterThanOrEqualTo(4.5),
            reason: '${pastel.name}, cover hue $hue: $text on $background',
          );
        }
      }
    }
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
    for (final spring in [AppMotion.bouncy, AppMotion.standard, AppMotion.flight]) {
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
    for (final hue in [null, 30.0]) {
      final dark = AppThemeChoice.dark.palette(Brightness.dark, coverHue: hue);
      final theme = buildAppTheme(AppThemeChoice.amoledBlack, Brightness.dark, coverHue: hue);
      expect(theme.scaffoldBackgroundColor, const Color(0xFF000000));
      expect(theme.colorScheme.primary, dark.primary);
      final card = theme.colorScheme.surfaceContainer;
      expect(card, isNot(const Color(0xFF000000)));
      expect(card.computeLuminance(), lessThan(dark.surface.computeLuminance()));
    }
  });
}
