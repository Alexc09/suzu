import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_typography.dart';
import 'package:music_player/core/theme/map_colors.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/music_map.dart';
import 'package:music_player/features/music_map/layout/town_tuning.dart';
import 'package:music_player/features/music_map/town/town_painter.dart';
import 'package:music_player/features/music_map/town/town_signs.dart';

import '../../../core/ui_test_kit.dart';
import 'town_test_kit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAppFonts);

  test('every place has a home of its own; a style is nearest to its own genre', () {
    Offset at(MapKind kind) => Offset(homeOf(kind).x, homeOf(kind).y);
    expect(everyKind.map(homeOf).toSet(), hasLength(everyKind.length));
    final genres = everyKind.where((kind) => !kind.isStyle);
    for (final kind in everyKind) {
      final home = at(kind);
      expect(home.dx > 0 && home.dx < 1 && home.dy > 0 && home.dy < 1, isTrue, reason: '$kind');
      final nearest = genres.reduce(
        (a, b) => (at(a) - home).distance <= (at(b) - home).distance ? a : b,
      );
      expect(nearest, kind.base);
    }
  });

  test('the same songs in any order give the same town', () {
    final map = mapWith(madeUpCounts);
    final turned = MusicMap(
      songIdsByKind: Map.fromEntries(map.songIdsByKind.entries.toList().reversed),
      notYetSongIds: const [],
      mixSongIds: const [],
    );
    List<Object> places(MusicMap map) => [
      for (final place in townOf(map, const Size(411, 520)).scene.layout.places)
        (place.kind, place.centre, place.radius),
    ];
    expect(places(turned), places(map));
  });

  test('a part gets a place beside the others, and a tap finds it', () {
    final scene = townOf(
      MusicMap(
        songIdsByKind: {
          MapKind('Latin'): [1, 2, 3],
          MapKind('Rock'): [4, 5],
          MapKind('Latin---Salsa'): [6, 7, 8, 9],
          MapKind('Rock---Heavy Metal'): [10],
        },
        notYetSongIds: const [],
        mixSongIds: const [],
      ),
      const Size(411, 520),
    ).scene;
    expect(
      scene.neighbourhoods.map((n) => n.kind),
      unorderedEquals([
        MapKind('Latin'),
        MapKind('Rock'),
        MapKind('Latin---Salsa'),
        MapKind('Rock---Heavy Metal'),
      ]),
    );
    for (final n in scene.neighbourhoods) {
      expect(scene.kindAt(n.place.centre), n.kind);
    }
  });

  test('no patch or house of a full town covers another or leaves', () {
    expect(fullTown, hasLength(const MusicMapTuning().mostNeighbourhoods));
    for (final room in const [Size(320, 280), Size(360, 460)]) {
      for (final map in fullTowns()) {
        final (:scene, signs: _, :size) = townOf(map, room);
        final places = scene.layout.places;
        final reason = '$room: ${map.songIdsByKind.keys}';
        expect(places, hasLength(fullTown.length), reason: reason);
        final outlines = [for (final place in places) place.outline()];
        final buildings = [
          for (final place in places) ...[place.square, ...place.houses],
        ];
        for (final (i, outline) in outlines.indexed) {
          expect(outline.every((Offset.zero & size).contains), isTrue, reason: reason);
          expect(
            outlines.skip(i + 1).any((o) => outlinesTouch(outline, o)),
            isFalse,
            reason: reason,
          );
        }
        for (final (i, building) in buildings.indexed) {
          expect(buildings.skip(i + 1).any(building.overlaps), isFalse, reason: reason);
        }
      }
    }
  });

  test('a name on two lines makes its sign only as wide as the longer line', () {
    double widthOf(String name) => measureSign(
      name: name,
      songs: 3,
      songsWords: (songs) => '$songs',
      smallWords: (name, songs) => '$name $songs',
      townWidth: 360,
      style: signStyle(),
    ).board.width;
    expect(widthOf('Folk, world and country'), widthOf('Folk, world and'));
  });

  test('the words on a sign are at least 12 px', () {
    final styles = AppTextStyles.standard();
    expect(styles.mapSignName.fontSize, greaterThanOrEqualTo(12));
    expect(styles.mapSignSongs.fontSize, greaterThanOrEqualTo(12));
  });

  test('a part and its sign are painted in the colours of its kind', () {
    final colors = MapColors.from(ColorScheme.fromSeed(seedColor: Colors.teal));
    for (final part in [
      MapKind('Latin---Salsa'),
      MapKind('Rock---Heavy Metal'),
      MapKind('Rock---Rock & Roll'),
    ]) {
      final own = colors.ofGenre(part.genre, shade: 1);
      final (:scene, :signs, size: box) = townOf(
        MusicMap(
          songIdsByKind: {
            part: const [1, 2, 3],
          },
          notYetSongIds: const [],
          mixSongIds: const [],
        ),
        const Size(411, 520),
      );
      expect(
        (Canvas canvas) => TownPainter(scene: scene, colors: colors).paint(canvas, box),
        paints..something((_, arguments) => _isPaintedIn(own.ground, arguments)),
      );
      expect(
        (Canvas canvas) => TownSignsPainter(signs: signs, colors: colors).paint(canvas, box),
        paints..something((_, arguments) => _isPaintedIn(own.signEdge, arguments)),
      );
    }
  });
}

bool _isPaintedIn(Color color, List<dynamic> arguments) =>
    arguments.whereType<Paint>().any((paint) => paint.color.toARGB32() == color.toARGB32());
