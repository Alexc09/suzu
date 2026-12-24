import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/core/theme/app_typography.dart';
import 'package:music_player/core/theme/map_colors.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/features/music_map/map_kind_names.dart';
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

List<TownSign> _signs(
  TownScene scene,
  List<int> counts,
  Size box, {
  double scale = 1,
  Brightness brightness = Brightness.light,
  String Function(MapKind)? nameOf,
  Map<MapKind, String> numbers = const {},
}) {
  final colors = _colorsOf(brightness);
  final map = mapWith(counts);
  return layoutTownSigns(
    scene: scene,
    texts: [
      for (final kind in biggestFirst(map))
        (
          kind: kind,
          name: nameOf?.call(kind) ?? mapKindName(AppLocalizationsEn(), kind),
          songs: '${map.songIdsOf(kind).length} songs',
          numbers: numbers[kind],
        ),
    ],
    width: box.width,
    height: box.height,
    nameStyle: TextStyle(
      color: colors.onSurface,
      fontFamily: AppFonts.display,
      fontSize: 12.5,
      height: 1.2,
      fontWeight: AppFontWeights.semiBoldPlus,
    ),
    songsStyle: TextStyle(
      color: colors.onSurfaceVariant,
      fontFamily: AppFonts.body,
      fontSize: 11,
      height: 1.25,
      fontWeight: FontWeight.w500,
    ),
    numbersStyle: TextStyle(
      color: colors.surface,
      fontFamily: AppFonts.body,
      fontSize: 12,
      height: 1.25,
      fontWeight: FontWeight.w700,
    ),
    textScaler: TextScaler.linear(scale),
  );
}

bool _anyTouch(List<TownSign> signs) =>
    signs.indexed.any((a) => signs.skip(a.$1 + 1).any((b) => a.$2.board.overlaps(b.board)));

void main() {
  setUpAll(loadAppFonts);

  for (final size in const [Size(320, 302), Size(360, 420), Size(411, 520), Size(800, 240)]) {
    for (final scale in const [1.0, 2.0]) {
      testWidgets(
        'signs on $size at ${scale}x: none cover each other or leave the sides or the bottom',
        (tester) async {
          final scene = TownScene.of(mapWith(madeUpCounts), size);
          final signs = _signs(scene, madeUpCounts, size, scale: scale);
          expect(signs, hasLength(madeUpCounts.length));
          expect(_anyTouch(signs), isFalse);
          for (final sign in signs) {
            expect(sign.board.left, greaterThanOrEqualTo(6 - 0.01));
            expect(sign.board.right, lessThanOrEqualTo(size.width - 6 + 0.01));
            expect(sign.board.bottom, lessThanOrEqualTo(size.height + 0.01));
          }
        },
      );
    }
  }

  testWidgets('a wide sign on a small patch at the side stays on the page', (tester) async {
    const counts = [900, 1, 900, 1, 900, 1, 900, 1, 900];
    const width = 320.0;
    final scene = TownScene.of(mapWith(counts), const Size(width, 302));
    final signs = _signs(
      scene,
      counts,
      const Size(width, 302),
      scale: 2,
      // As long as a name may be in another language.
      nameOf: (_) => 'Slow music for a rainy afternoon',
    );
    final centres = {for (final n in scene.neighbourhoods) n.kind: n.place.centre.dx};
    final moved = signs.where((s) => (s.board.center.dx - centres[s.kind]!).abs() > 1);
    expect(moved, isNotEmpty, reason: 'no sign was near a side: the test says nothing');
    for (final sign in signs) {
      expect(sign.board.left, greaterThanOrEqualTo(6 - 0.01));
      expect(sign.board.right, lessThanOrEqualTo(width - 6 + 0.01));
    }
  });

  testWidgets('sign words stop growing at 1.3x', (tester) async {
    final scene = TownScene.of(mapWith(madeUpCounts), const Size(411, 520));
    double width(double scale) =>
        _signs(scene, const [120], const Size(411, 520), scale: scale).single.board.width;
    expect(width(1.3), greaterThan(width(1)));
    expect(width(2), width(1.3));
  });

  test('painted again only for another scene or theme', () {
    final scene = TownScene.of(mapWith(madeUpCounts), const Size(411, 520));
    final other = TownScene.of(mapWith(madeUpCounts), const Size(360, 420));
    TownPainter painter(TownScene scene, Brightness brightness) =>
        TownPainter(scene: scene, colors: _colorsOf(brightness));
    final old = painter(scene, Brightness.light);
    expect(painter(scene, Brightness.light).shouldRepaint(old), isFalse);
    expect(painter(other, Brightness.light).shouldRepaint(old), isTrue);
    expect(painter(scene, Brightness.dark).shouldRepaint(old), isTrue);
  });

  testWidgets('the small movements do not paint the still town again', (tester) async {
    final scene = TownScene.of(mapWith(madeUpCounts), const Size(411, 520));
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
      const size = Size(411, 520);
      final colors = _colorsOf(brightness);
      final scene = TownScene.of(mapWith(madeUpCounts), size);
      final time = ValueNotifier(const Duration(milliseconds: 4300));
      addTearDown(time.dispose);
      const pictureScale = 3.0;
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)..scale(pictureScale);
      final signs = _signs(scene, madeUpCounts, size, brightness: brightness);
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
