import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/core/theme/map_colors.dart';
import 'package:music_player/features/music_map/town/town_life_painter.dart';
import 'package:music_player/features/music_map/town/town_painter.dart';
import 'package:music_player/features/music_map/town/town_scene.dart';
import 'package:music_player/features/music_map/town/town_signs.dart';

import '../../../core/ui_test_kit.dart';
import 'town_test_kit.dart';

/// Give a folder to look at the pictures: `--dart-define=TOWN_PICTURES=<folder>`.
const _pictureFolder = String.fromEnvironment('TOWN_PICTURES');

MapColors _colorsOf(Brightness brightness) =>
    MapColors.from(buildAppTheme(AppThemeChoice.system, brightness).colorScheme);

bool _anyTouch(List<TownSign> signs) =>
    signs.indexed.any((a) => signs.skip(a.$1 + 1).any((b) => a.$2.board.overlaps(b.board)));

void main() {
  setUpAll(loadAppFonts);

  for (final room in const [Size(320, 302), Size(360, 420), Size(411, 520), Size(800, 240)]) {
    for (final scale in const [1.0, 2.0]) {
      test('signs in $room at ${scale}x: none cover each other or leave the town', () {
        final (scene: _, :signs, :size) = townOf(mapWith(madeUpCounts), room, textScale: scale);
        expect(signs, hasLength(madeUpCounts.length));
        expect(_anyTouch(signs), isFalse);
        for (final sign in signs) {
          expect((Offset.zero & size).expandToInclude(sign.board), Offset.zero & size);
        }
      });
    }
  }

  test('the longest names at the largest text stay on a narrow page', () {
    final (scene: _, :signs, :size) = townOf(
      mapWith(const [900, 1, 900, 1, 900, 1, 900, 1, 900]),
      const Size(180, 302),
      textScale: 2,
      // As long as a name may be in another language.
      nameOf: (_) => 'Slow music for a rainy afternoon',
    );
    for (final sign in signs) {
      expect((Offset.zero & size).expandToInclude(sign.board), Offset.zero & size);
    }
  });

  test('sign words stop growing at 1.3x', () {
    double width(double scale) => townOf(
      mapWith(const [120]),
      const Size(411, 520),
      textScale: scale,
    ).signs.single.board.width;
    expect(width(1.3), greaterThan(width(1)));
    expect(width(2), width(1.3));
  });

  test('a sign is as wide with 3 songs as with 999, and a small one with 1 as with 2', () {
    double width(int songs) =>
        townOf(mapWith([songs]), const Size(411, 520)).signs.single.board.width;
    expect(width(1), width(2));
    expect(width(3), width(999));
    expect(width(1000), greaterThan(width(999)));
  });

  test('painted again only for another scene or theme', () {
    final scene = townOf(mapWith(madeUpCounts), const Size(411, 520)).scene;
    final other = townOf(mapWith(madeUpCounts), const Size(360, 420)).scene;
    TownPainter painter(TownScene scene, Brightness brightness) =>
        TownPainter(scene: scene, colors: _colorsOf(brightness));
    final old = painter(scene, Brightness.light);
    expect(painter(scene, Brightness.light).shouldRepaint(old), isFalse);
    expect(painter(other, Brightness.light).shouldRepaint(old), isTrue);
    expect(painter(scene, Brightness.dark).shouldRepaint(old), isTrue);
  });

  testWidgets('the small movements do not paint the still town again', (tester) async {
    final scene = townOf(mapWith(madeUpCounts), const Size(411, 520)).scene;
    final colors = _colorsOf(Brightness.light);
    final time = ValueNotifier(Duration.zero);
    addTearDown(time.dispose);
    final still = _CountingPainter(scene: scene, colors: colors);
    await tester.pumpWidget(
      Stack(
        textDirection: TextDirection.ltr,
        children: [
          RepaintBoundary(
            child: CustomPaint(painter: still, size: Size.infinite),
          ),
          CustomPaint(
            painter: TownLifePainter(scene: scene, colors: colors, time: time),
            size: Size.infinite,
          ),
        ],
      ),
    );
    expect(still.paintings, 1);
    final life = tester.renderObject<RenderCustomPaint>(find.byType(CustomPaint).last);
    time.value = const Duration(milliseconds: 500);
    expect(life.debugNeedsPaint, isTrue);
    await tester.pump();
    expect(still.paintings, 1);
  });

  for (final brightness in Brightness.values) {
    testWidgets('the whole town draws, ${brightness.name}', (tester) async {
      final colors = _colorsOf(brightness);
      final (:scene, :signs, :size) = townOf(mapWith(madeUpCounts), const Size(411, 520));
      final time = ValueNotifier(const Duration(milliseconds: 4300));
      addTearDown(time.dispose);
      const pictureScale = 3.0;
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)..scale(pictureScale);
      for (final painter in <CustomPainter>[
        GrassPainter(colors),
        TownPainter(scene: scene, colors: colors),
        TownLifePainter(scene: scene, colors: colors, time: time),
        TownSignsPainter(signs: signs, colors: colors),
        BirdsPainter(colors: colors, time: time),
      ]) {
        painter.paint(canvas, size);
      }
      final picture = recorder.endRecording();
      if (_pictureFolder.isEmpty) return picture.dispose();
      await tester.runAsync(() async {
        final image = await picture.toImage(
          (size.width * pictureScale).round(),
          (size.height * pictureScale).round(),
        );
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        File('$_pictureFolder/town-${brightness.name}.png')
          ..parent.createSync(recursive: true)
          ..writeAsBytesSync(png!.buffer.asUint8List());
      });
    });
  }
}

class _CountingPainter extends TownPainter {
  _CountingPainter({required super.scene, required super.colors});

  int paintings = 0;

  @override
  void paint(Canvas canvas, Size size) {
    paintings++;
    super.paint(canvas, size);
  }
}
