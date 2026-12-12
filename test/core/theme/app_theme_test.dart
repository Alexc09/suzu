import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/core/theme/app_colors.dart';
import 'package:music_player/core/theme/app_motion.dart';
import 'package:music_player/core/theme/app_palette.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/theme/app_typography.dart';
import 'package:music_player/core/theme/brand_colors.dart';
import 'package:music_player/core/theme/pastel_palettes.dart';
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

  const pastels = [
    AppThemeChoice.candy,
    AppThemeChoice.sky,
    AppThemeChoice.cloud,
    AppThemeChoice.fox,
  ];

  test('without a cover hue every theme has its own colours', () {
    for (final choice in AppThemeChoice.values.where((choice) => !pastels.contains(choice))) {
      expect(
        choice.palette(Brightness.light),
        AppThemeChoice.light.palette(Brightness.light, coverHue: tonalDefaultHue),
      );
    }
    expect({
      for (final pastel in pastels) pastel.palette(Brightness.light).surface,
    }, hasLength(pastels.length));
    expect(pastels.every((pastel) => pastel.isPastel), isTrue);
  });

  test('every pastel colour is the design\'s (tonal-themes.css)', () {
    // --bg --sc --sch --primary --on-primary --sec --on-sec --on --muted --outline --inv --on-inv
    // --inv-primary --mini-bg, then the scrim, the shadow and the own hue.
    const design = {
      AppThemeChoice.candy: (
        'fcdcdf facbd8 f6bacd 8e2459 ffffff b0efef 0e4a4c 2e1426 5e3a52 d792ac 3a2737 ffeff4 '
            'f498c2 feffbf',
        Color.fromRGBO(46, 20, 38, 0.38),
        Color.fromRGBO(120, 40, 80, 0.16),
        358,
      ),
      AppThemeChoice.sky: (
        'd1ebf6 bce0f0 a9d5ea 0d5280 ffffff f9d3e3 6a2448 0c2231 36505f 7fb4cd 163247 e6f3fa '
            '7cc8f4 fefbba',
        Color.fromRGBO(12, 34, 49, 0.38),
        Color.fromRGBO(20, 80, 120, 0.16),
        236,
      ),
      AppThemeChoice.cloud: (
        'f1e4fd fddfe3 e4d0f6 335687 ffffff cfe6fa 1f4266 272033 544a64 bfa5d2 34303f fef0f2 '
            'd4e9fa f4f4d0',
        Color.fromRGBO(39, 32, 51, 0.36),
        Color.fromRGBO(90, 60, 130, 0.14),
        300,
      ),
      AppThemeChoice.fox: (
        'ffe8d4 ffdbbf ffcca6 983300 ffffff 2b1b14 ff8a47 2a140a 683c26 e39a6a 2b1b14 fff0e4 '
            'ff8a47 ff6200',
        Color.fromRGBO(42, 20, 10, 0.4),
        Color.fromRGBO(150, 60, 10, 0.16),
        45,
      ),
    };
    for (final MapEntry(key: theme, value: (colours, scrim, shadow, hue)) in design.entries) {
      final palette = theme.palette(Brightness.light);
      expect(
        [
          for (final colour in [
            palette.surface,
            palette.surfaceContainer,
            palette.surfaceContainerHigh,
            palette.primary,
            palette.onPrimary,
            palette.secondaryContainer,
            palette.onSecondaryContainer,
            palette.onSurface,
            palette.onSurfaceVariant,
            palette.outlineVariant,
            palette.inverseSurface,
            palette.onInverseSurface,
            palette.inversePrimary,
            palette.miniPlayer,
          ])
            colour.toARGB32().toRadixString(16).substring(2),
        ].join(' '),
        colours,
        reason: theme.name,
      );
      expect(palette.scrim, scrim);
      expect({for (final layer in palette.shadows) layer.color}, {shadow});
      expect(palette.hue, hue);
      expect(buildAppTheme(theme, Brightness.light).colorScheme.error, oklch(0.43, 0.16, 25));
    }
  });

  test('a pastel theme with a cover hue: only the main colour follows, on Now playing all do', () {
    const hue = 150.0;
    for (final pastel in pastels) {
      final own = buildAppTheme(pastel, Brightness.light);
      final app = buildAppTheme(pastel, Brightness.light, coverHue: hue);
      List<Color> staying(ColorScheme colors) => [
        colors.surface,
        colors.surfaceContainer,
        colors.surfaceContainerHigh,
        colors.secondaryContainer,
        colors.onSecondaryContainer,
        colors.onSurface,
        colors.onSurfaceVariant,
        colors.outlineVariant,
        colors.inverseSurface,
        colors.onInverseSurface,
      ];
      expect(staying(app.colorScheme), staying(own.colorScheme));
      expect(app.extension<AppColors>()!.miniPlayer, own.extension<AppColors>()!.miniPlayer);
      expect(app.colorScheme.primary, oklch(0.4, 0.12, hue));
      expect(app.colorScheme.inversePrimary, oklch(0.82, 0.1, hue));

      final page = app.extension<NowPlayingTheme>()!.data.colorScheme;
      expect(page.primary, app.colorScheme.primary);
      expect(page.surface, oklch(0.945, 0.035, hue));
      expect(page.surfaceContainer, oklch(0.915, 0.045, hue));
      expect(page.surfaceContainerHigh, oklch(0.885, 0.065, hue));
      expect(page.secondaryContainer, oklch(0.86, 0.07, hue));
      expect(page.onSecondaryContainer, oklch(0.24, 0.05, hue));
      expect(page.onSurface, oklch(0.22, 0.03, hue));
      expect(page.onSurfaceVariant, oklch(0.4, 0.03, hue));
      expect(page.outlineVariant, oklch(0.72, 0.05, hue));

      // No hue: the switch is off, or the cover has no colour.
      expect(own.extension<NowPlayingTheme>()!.data.colorScheme, own.colorScheme);
    }
  });

  test('pastel themes are light also while the phone is dark', () {
    for (final pastel in pastels) {
      expect(pastel.themeMode, ThemeMode.light);
    }
  });

  double contrast(Color a, Color b) {
    final lights = [a.computeLuminance(), b.computeLuminance()]..sort();
    return (lights.last + 0.05) / (lights.first + 0.05);
  }

  test('pastel text keeps 4.5:1 on every surface, with its own colours and any cover hue', () {
    for (final pastel in pastels) {
      for (final hue in [null, for (var hue = 0.0; hue < 360; hue += 10) hue]) {
        final app = buildAppTheme(pastel, Brightness.light, coverHue: hue);
        // The mini player's words and buttons are in the words colour (mini_player.dart).
        final mini = app.extension<AppColors>()!.miniPlayer;
        expect(
          contrast(app.colorScheme.onSurface, mini),
          greaterThanOrEqualTo(4.5),
          reason: '${pastel.name}, cover hue $hue: words on the mini player',
        );
        for (final colors in [
          app.colorScheme,
          app.extension<NowPlayingTheme>()!.data.colorScheme,
        ]) {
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
    }
  });

  test('Fox has the contrast the design calculated (tonal-themes.css)', () {
    final colors = buildAppTheme(AppThemeChoice.fox, Brightness.light).colorScheme;
    final mini = PastelPalettes.fox.miniPlayer;
    final surfaces = [colors.surface, colors.surfaceContainer, colors.surfaceContainerHigh];
    double lowest(Color text) =>
        surfaces.map((surface) => contrast(text, surface)).reduce((a, b) => a < b ? a : b);
    // Each figure is the design's, rounded to one decimal.
    for (final (name, measured, design) in [
      ('words', lowest(colors.onSurface), 12.0),
      ('muted words', lowest(colors.onSurfaceVariant), 6.4),
      ('the main colour as text', lowest(colors.primary), 5.1),
      ('white on a button', contrast(colors.onPrimary, colors.primary), 7.5),
      (
        'orange icons on the dark tiles',
        contrast(colors.onSecondaryContainer, colors.secondaryContainer),
        7.1,
      ),
      ('words on the mini player', contrast(colors.onSurface, mini), 5.8),
      ('the wordmark on the page', contrast(BrandColors.wordmarkOnLight, colors.surface), 3.3),
    ]) {
      expect(measured, greaterThanOrEqualTo(design - 0.05), reason: name);
    }
    expect(mini, BrandColors.bell);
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
