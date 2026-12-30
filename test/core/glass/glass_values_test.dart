import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/glass/glass_drop.dart';
import 'package:music_player/core/glass/glass_pane_uniforms.dart';
import 'package:music_player/core/glass/glass_picture.dart';
import 'package:music_player/core/glass/glass_values.dart';
import 'package:music_player/core/theme/app_colors.dart';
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
      GlassKind.timedUndo: (28.0, 7.0, 0.46, 20.0, 18.0),
      GlassKind.playerControls: (36.0, 7.0, 0.34, 22.0, 16.0),
    };
    for (final MapEntry(key: kind, value: numbers) in table.entries) {
      expect((kind.radius, kind.blur, kind.tint, kind.bezel, kind.bend), numbers, reason: '$kind');
    }
    final veils = GlassKind.values.where((kind) => kind.style == GlassStyle.veil);
    expect(GlassKind.values, unorderedEquals([...table.keys, ...veils]));
  });

  test('menus and sheets take the card colour, the rest page colour, solid: a higher surface', () {
    final theme = buildAppTheme(AppThemeChoice.system, Brightness.light);
    final colors = theme.colorScheme;
    final appColors = theme.extension<AppColors>()!;
    Color tint(GlassKind kind) => kind.tintColor(colors, appColors);
    Color solid(GlassKind kind) => kind.solidColor(colors, appColors);
    expect(tint(GlassKind.sheet), colors.surfaceContainer.withValues(alpha: 0.84));
    expect(solid(GlassKind.sheet), colors.surfaceContainer);
    expect(tint(GlassKind.miniPlayer), colors.surface.withValues(alpha: 0.5));
    expect(solid(GlassKind.miniPlayer), colors.surfaceContainerHigh);
    expect(solid(GlassKind.topVeil), colors.surface);
  });

  test('a pastel theme has its yellow mini player and a calmer edge', () {
    final theme = buildAppTheme(AppThemeChoice.candy, Brightness.light);
    final appColors = theme.extension<AppColors>()!;
    const yellow = Color(0xFFFEFFBF);
    const mini = GlassKind.miniPlayer;
    expect(mini.tintColor(theme.colorScheme, appColors), yellow.withValues(alpha: 0.78));
    expect(mini.solidColor(theme.colorScheme, appColors), yellow);
    final tone = GlassTone.of(Brightness.light, isPastel: true);
    expect((tone.lensSaturation, tone.rimSaturation, tone.rimBrightness), (1.15, 1.4, 1.05));
    expect((GlassTone.light.lensSaturation, GlassTone.light.rimSaturation), (1.5, 2.6));
  });

  for (final brightness in Brightness.values) {
    for (final theme in AppThemeChoice.values) {
      test('solid pieces are opaque and keep 4.5:1 text contrast: $theme, $brightness', () {
        final data = buildAppTheme(theme, brightness);
        final colors = data.colorScheme;
        for (final kind in GlassKind.values) {
          final surface = kind.solidColor(colors, data.extension<AppColors>()!);
          expect(surface.a, 1, reason: '$kind');
          final lights = [surface.computeLuminance(), colors.onSurface.computeLuminance()]..sort();
          expect((lights.last + 0.05) / (lights.first + 0.05), greaterThan(4.5), reason: '$kind');
        }
      });
    }
  }

  for (final theme in AppThemeChoice.values) {
    for (final brightness in Brightness.values) {
      testWidgets('the words on a solid drop keep 4.5:1: $theme, $brightness', (tester) async {
        late GlassControlColors controls;
        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(theme, brightness),
            home: Builder(
              builder: (context) {
                controls = GlassControlColors.of(context);
                return const SizedBox();
              },
            ),
          ),
        );
        double contrast(Color a, Color b) {
          final lights = [a.computeLuminance(), b.computeLuminance()]..sort();
          return (lights.last + 0.05) / (lights.first + 0.05);
        }

        final colors = controls.colors;
        // The bar's and the tabs' picked word is in the text colour; a choice's in the icon colour.
        for (final (kind, word) in [
          (GlassDropKind.bottomBar, colors.onSurface),
          (GlassDropKind.libraryTabs, colors.onSurface),
          (GlassDropKind.choice, colors.onSecondaryContainer),
        ]) {
          final drop = kind.look(controls, isGlass: false).top;
          expect(contrast(word, drop), greaterThanOrEqualTo(4.5), reason: '$kind');
        }
      });
    }
  }

  test('the shader gets one number per uniform, for every kind and theme', () {
    const floatUniforms = 40;
    for (final kind in GlassKind.values) {
      for (final brightness in Brightness.values) {
        final uniforms = glassPaneUniforms(
          kind: kind,
          tone: GlassTone.of(brightness),
          colors: buildAppTheme(AppThemeChoice.system, brightness).colorScheme,
          tint: const Color(0x80FFFFFF),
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

  test('messages have no rim and only a faint reflection, other pieces keep theirs', () {
    List<double> edgeOf(GlassKind kind) => glassPaneUniforms(
      kind: kind,
      tone: GlassTone.light,
      colors: buildAppTheme(AppThemeChoice.light, Brightness.light).colorScheme,
      tint: const Color(0x80FFFFFF),
      size: const Size(100, 50),
      radius: 10,
      pixelRatio: 2,
      origin: Offset.zero,
      scale: const Size(1, 1),
      area: const Size(400, 800),
      texels: const Size(416, 832),
      // Brightness of the rim, then the reflection at the top and elsewhere.
    ).sublist(30, 33);
    const tone = GlassTone.light;
    for (final kind in GlassKind.values) {
      final isMessage = kind == GlassKind.snackbar || kind == GlassKind.timedUndo;
      expect(kind.hasSoftEdge, isMessage, reason: '$kind');
      final [rim, top, edge] = edgeOf(kind);
      expect(rim, isMessage ? 0 : tone.rimBrightness, reason: '$kind');
      expect(top, lessThanOrEqualTo(isMessage ? 0.3 : tone.topLight), reason: '$kind');
      expect(edge, lessThanOrEqualTo(isMessage ? 0.12 : tone.edgeLight), reason: '$kind');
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
