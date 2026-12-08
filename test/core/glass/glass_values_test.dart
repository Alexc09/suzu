import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/glass/glass_drop.dart';
import 'package:music_player/core/glass/glass_pane_uniforms.dart';
import 'package:music_player/core/glass/glass_picture.dart';
import 'package:music_player/core/glass/glass_values.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/core/theme/app_theme.dart';

void main() {
  test('each part has the numbers of the design table (§1a, §1b)', () {
    // radius, blur, tint, bezel, bend
    const table = {
      GlassKind.bottomBar: (0.0, 16.0, 0.46, 16.0, 10.0),
      GlassKind.miniPlayer: (32.0, 10.0, 0.50, 24.0, 20.0),
      GlassKind.topButton: (22.0, 5.0, 0.44, 14.0, 10.0),
      GlassKind.menu: (24.0, 7.0, 0.62, 18.0, 14.0),
      GlassKind.sheet: (32.0, 12.0, 0.84, 26.0, 18.0),
      GlassKind.snackbar: (24.0, 7.0, 0.70, 16.0, 12.0),
      GlassKind.undoCard: (28.0, 7.0, 0.70, 18.0, 13.0),
      GlassKind.playerControls: (36.0, 7.0, 0.34, 22.0, 16.0),
    };
    for (final MapEntry(key: kind, value: numbers) in table.entries) {
      expect((kind.radius, kind.blur, kind.tint, kind.bezel, kind.bend), numbers, reason: '$kind');
    }
    final veils = GlassKind.values.where((kind) => kind.style == GlassStyle.veil);
    expect(GlassKind.values, unorderedEquals([...table.keys, ...veils]));
  });

  test('menus and sheets take the card colour, the rest page colour, solid: a higher surface', () {
    final colors = buildAppTheme(AppThemeChoice.system, Brightness.light).colorScheme;
    expect(GlassKind.sheet.tintColor(colors), colors.surfaceContainer);
    expect(GlassKind.sheet.solidColor(colors), colors.surfaceContainer);
    expect(GlassKind.miniPlayer.tintColor(colors), colors.surface);
    expect(GlassKind.miniPlayer.solidColor(colors), colors.surfaceContainerHigh);
    expect(GlassKind.topVeil.solidColor(colors), colors.surface);
  });

  for (final brightness in Brightness.values) {
    for (final theme in AppThemeChoice.values) {
      test('solid pieces are opaque and keep 4.5:1 text contrast: $theme, $brightness', () {
        final colors = buildAppTheme(theme, brightness).colorScheme;
        for (final kind in GlassKind.values) {
          final surface = kind.solidColor(colors);
          expect(surface.a, 1, reason: '$kind');
          final lights = [surface.computeLuminance(), colors.onSurface.computeLuminance()]..sort();
          expect((lights.last + 0.05) / (lights.first + 0.05), greaterThan(4.5), reason: '$kind');
        }
      });
    }
  }

  test('the shader gets one number per uniform, for every kind and theme', () {
    const floatUniforms = 38;
    for (final kind in GlassKind.values) {
      for (final brightness in Brightness.values) {
        final uniforms = glassPaneUniforms(
          kind: kind,
          tone: GlassTone.of(brightness),
          colors: buildAppTheme(AppThemeChoice.system, brightness).colorScheme,
          size: const Size(100, 50),
          radius: 10,
          pixelRatio: 2,
          origin: Offset.zero,
          scale: const Size(1, 1),
          area: const Size(400, 800),
          texels: const Size(416, 832),
        );
        expect(uniforms, hasLength(floatUniforms), reason: '$kind');
      }
    }
  });

  test('the picture has whole texels at every level', () {
    final texels = GlassPicture.texelsFor(const Size(411, 891), 2.625 / 3);
    expect(texels.width % 32, 0);
    expect(texels.height % 32, 0);
    expect(texels.width, inInclusiveRange(411 * 0.875, 411 * 0.875 + 32));
  });

  group('the drop on its way', () {
    const from = Rect.fromLTWH(20, 8, 80, 36);
    const to = Rect.fromLTWH(220, 8, 100, 36);

    test('starts and ends exactly on the words', () {
      expect(glassDropOnItsWay(from, to, 0), from);
      expect(glassDropOnItsWay(from, to, 1), to);
    });

    test('its front runs ahead in both directions, and it gets flatter', () {
      final right = glassDropOnItsWay(from, to, 0.12);
      expect(right.width, greaterThan(to.width));
      expect(right.height, lessThan(to.height));
      expect((right.right - from.right) / 220, greaterThan((right.left - from.left) / 200));
      final left = glassDropOnItsWay(to, from, 0.12);
      expect((to.left - left.left) / 200, greaterThan((to.right - left.right) / 220));
      expect(right.center.dy, to.center.dy);
    });
  });
}
