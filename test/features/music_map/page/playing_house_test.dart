import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/map_colors.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/music_map.dart';
import 'package:music_player/features/music_map/page/town_view.dart';
import 'package:music_player/features/music_map/town/house_shape.dart';
import 'package:music_player/features/music_map/town/playing_house.dart';
import 'package:music_player/features/music_map/town/town_painter.dart';
import 'package:music_player/features/music_map/town/town_scene.dart';
import 'package:music_player/platform/now_playing_song.dart';

import '../../../core/ui_test_kit.dart';
import '../../../data/music_map/map_test_kit.dart';
import '../town/town_test_kit.dart';

/// Give a folder to look at the pictures: `--dart-define=MAP_PICTURES=<folder>`.
const _pictureFolder = String.fromEnvironment('MAP_PICTURES');

const _town = Size(411, 520);
const _pixelRatio = 3.0;

Finder _painted<T extends CustomPainter>() =>
    find.byWidgetPredicate((w) => w is CustomPaint && w.painter is T);

T _painter<T extends CustomPainter>(WidgetTester tester) =>
    tester.widget<CustomPaint>(_painted<T>()).painter! as T;

/// What [T] painted last: another one each time it paints again.
Layer _drawing<T extends CustomPainter>(WidgetTester tester) {
  Layer layer = tester
      .renderObject<RenderRepaintBoundary>(
        find.ancestor(of: _painted<T>(), matching: find.byType(RepaintBoundary)).first,
      )
      .debugLayer!;
  while (layer is ContainerLayer) {
    layer = layer.firstChild!;
  }
  return layer;
}

void main() {
  setUpAll(loadAppFonts);

  late StreamController<({int? songId, bool isPlaying})> playing;

  Future<void> play(WidgetTester tester, int? songId, {bool isPlaying = true}) async {
    playing.add((songId: songId, isPlaying: isPlaying));
    await tester.pump();
    await tester.pump();
  }

  Future<void> showTown(WidgetTester tester, MusicMap map, {List<MapKind> walkStops = const []}) =>
      tester.pumpWidget(
        ProviderScope(
          overrides: [nowPlayingSongProvider.overrideWith((ref) => playing.stream)],
          child: themedApp(
            Align(
              alignment: Alignment.topLeft,
              child: RepaintBoundary(
                key: const Key('town'),
                child: SizedBox.fromSize(
                  size: _town,
                  child: TownView(
                    map: map,
                    label: 'the town',
                    time: null,
                    onVisit: (_) {},
                    walkStops: walkStops,
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  setUp(() => playing = StreamController.broadcast());
  tearDown(() => playing.close());

  void usePage(WidgetTester tester) =>
      usePhoneWindow(tester, size: const Size(411, 800), pixelRatio: _pixelRatio);

  testWidgets(
    'the house of the song playing is lit, also paused; one without a house lights none',
    (tester) async {
      usePage(tester);
      final map = mapWith(madeUpCounts);
      await showTown(tester, map);
      TownHouse? lit() => _painter<PlayingHousePainter>(tester).house;
      expect(lit(), isNull);

      final scene = _painter<TownPainter>(tester).scene;
      for (final neighbourhood in scene.neighbourhoods) {
        final songIds = map.songIdsOf(neighbourhood.kind);
        final housed = songIds.take(neighbourhood.houses.length).toList();
        expect({for (final house in neighbourhood.houses) house.songId}, housed.toSet());
        await play(tester, housed.last);
        expect(lit(), same(neighbourhood.houses.singleWhere((h) => h.songId == housed.last)));
        await play(tester, housed.last, isPlaying: false);
        expect(lit()?.songId, housed.last, reason: 'paused');
        await play(tester, songIds.last);
        expect(lit(), isNull, reason: 'song ${songIds.last} has no house');
      }
      await play(tester, 1);
      expect(lit()?.songId, 1);
      await play(tester, null);
      expect(lit(), isNull);
    },
  );

  testWidgets('a song change paints only the lit house again', (tester) async {
    usePage(tester);
    await showTown(tester, mapWith(madeUpCounts));
    await play(tester, 1);
    final town = tester.widget(_painted<TownPainter>());
    final townDrawing = _drawing<TownPainter>(tester);
    final litDrawing = _drawing<PlayingHousePainter>(tester);

    await play(tester, 2);
    expect(_painter<PlayingHousePainter>(tester).house?.songId, 2);
    expect(_drawing<PlayingHousePainter>(tester), isNot(same(litDrawing)));
    expect(_drawing<TownPainter>(tester), same(townDrawing));
    expect(tester.widget(_painted<TownPainter>()), same(town), reason: 'the town was not built');

    final paused = _drawing<PlayingHousePainter>(tester);
    await play(tester, 2, isPlaying: false);
    expect(_drawing<PlayingHousePainter>(tester), same(paused));
  });

  testWidgets('songs that join the town leave the lit house where it is', (tester) async {
    usePage(tester);
    final before = mapWith(const [60, 40]);
    await showTown(tester, before);
    await play(tester, 1);
    final house = _painter<PlayingHousePainter>(tester).house;
    expect(house?.songId, 1);

    // The new song is the most played one: a new town would give it the first house.
    const joined = 500;
    await showTown(
      tester,
      MusicMap(
        songIdsByKind: {
          for (final MapEntry(key: kind, value: songIds) in before.songIdsByKind.entries)
            kind: [if (kind == nineGenres.first) joined, ...songIds],
        },
        notYetSongIds: const [],
        mixSongIds: const [],
      ),
    );
    expect(_painter<PlayingHousePainter>(tester).house, same(house));
    await play(tester, joined);
    expect(_painter<PlayingHousePainter>(tester).house, isNull);
  });

  testWidgets('with a walk, a lit house off it fades with its neighbourhood', (tester) async {
    usePage(tester);
    final map = mapWith(madeUpCounts);
    final stops = [nineGenres[0], nineGenres[1]];
    await showTown(tester, map, walkStops: stops);
    double shown<T extends CustomPainter>() => tester
        .widget<FadeTransition>(
          find.ancestor(of: _painted<T>(), matching: find.byType(FadeTransition)).first,
        )
        .opacity
        .value;
    await play(tester, map.songIdsOf(nineGenres[1]).first);
    expect(shown<PlayingHousePainter>(), 1);
    await play(tester, map.songIdsOf(nineGenres[2]).first);
    expect(shown<PlayingHousePainter>(), lessThan(0.5));
    expect(shown<PlayingHousePainter>(), shown<OffWalkPainter>());
  });

  testWidgets('every window is lit and a warm glow lies round the house', (tester) async {
    usePage(tester);
    await showTown(tester, mapWith(madeUpCounts));
    final scene = _painter<TownPainter>(tester).scene;
    final colors = MapColors.of(tester.element(find.byType(TownView)));
    // A house with dark windows, the biggest one: there is something to light.
    final house = [
      for (final n in scene.neighbourhoods)
        for (final house in n.houses)
          if (house.windows.every((window) => window != HouseWindow.lit)) house,
    ].reduce((a, b) => a.box.width >= b.box.width ? a : b);

    Future<(ui.Image, Color Function(Offset))> picture() async {
      final page = tester.renderObject<RenderRepaintBoundary>(find.byKey(const Key('town')));
      return (await tester.runAsync(() async {
        final image = await page.toImage(pixelRatio: _pixelRatio);
        final bytes = (await image.toByteData())!;
        Color colorAt(Offset at) {
          final x = (at.dx * _pixelRatio).floor();
          final y = (at.dy * _pixelRatio).floor();
          final rgba = bytes.getUint32((y * image.width + x) * 4);
          return Color((rgba & 0xFF) << 24 | rgba >> 8);
        }

        return (image, colorAt);
      }))!;
    }

    final windows = [
      for (final window in HouseShape.windows)
        MatrixUtils.transformPoint(houseTransform(house), window.getBounds().center),
    ];
    final beside = house.box.centerLeft + const Offset(-1, 8);
    final (_, dark) = await picture();
    await play(tester, house.songId);
    final (image, lit) = await picture();
    for (final window in windows) {
      expect(dark(window), isNot(isSameColorAs(colors.litWindow)));
      expect(lit(window), isSameColorAs(colors.litWindow));
    }
    double yellow(Color color) => (color.r + color.g) / 2 - color.b;
    expect(yellow(lit(beside)), greaterThan(yellow(dark(beside)) + 0.05));

    if (_pictureFolder.isEmpty) return;
    await tester.runAsync(() async {
      Future<void> save(ui.Image image, String name) async {
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        File('$_pictureFolder/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
      }

      await save(image, 'town-lit-house');
      final page = tester.renderObject<RenderRepaintBoundary>(find.byKey(const Key('town')));
      final close = (page.debugLayer! as OffsetLayer).toImage(
        house.box.inflate(50),
        pixelRatio: _pixelRatio * 3,
      );
      await save(await close, 'town-lit-house-close');
    });
  });
}
