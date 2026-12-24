import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/core/theme/app_typography.dart';
import 'package:music_player/core/theme/map_colors.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/music_map.dart';
import 'package:music_player/features/music_map/layout/stable_random.dart';
import 'package:music_player/features/music_map/layout/town_layout.dart';
import 'package:music_player/features/music_map/layout/town_tuning.dart';
import 'package:music_player/features/music_map/map_kind_names.dart';
import 'package:music_player/features/music_map/town/town_painter.dart';
import 'package:music_player/features/music_map/town/town_scene.dart';
import 'package:music_player/features/music_map/town/town_signs.dart';

import '../../../core/ui_test_kit.dart';
import 'town_test_kit.dart';

/// Name, middle, radius and houses of each neighbourhood.
List<String> _placesOf(TownScene scene) => [
  for (final Neighbourhood(:kind, :place) in scene.neighbourhoods)
    '${kind.name} ${place.centre.dx.toStringAsFixed(1)} ${place.centre.dy.toStringAsFixed(1)} '
        '${place.radius.toStringAsFixed(1)} ${place.houses.length}',
];

/// Songs per neighbourhood of a made-up full town.
const _fullTown = [168, 78, 55, 52, 49, 49, 45, 41, 31, 28, 25, 15, 10, 15, 15, 15];

/// Full towns: neighbourhoods from everywhere, and the nine with the parts of one or two kinds, whose
/// homes are close together.
Iterable<MusicMap> _fullTowns() sync* {
  final random = Random(16);
  for (var round = 0; round < 100; round++) {
    final nine = [...MapKind.nine]..shuffle(random);
    final kinds = round.isEven
        ? ([...MapKind.values]..shuffle(random))
        : [
            ...nine,
            for (final kind in nine) ...MapKind.values.where((k) => k.isPart && k.base == kind),
          ];
    final counts = [..._fullTown]..shuffle(random);
    yield MusicMap(
      songIdsByKind: {
        for (final (i, count) in counts.indexed)
          kinds[i]: [for (var n = 0; n < count; n++) 100 * i + n],
      },
      notYetSongIds: const [],
      mixSongIds: const [],
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAppFonts);

  group('a town without parts is as it was before there were parts:', () {
    test('two towns, measured then', () {
      expect(_placesOf(TownScene.of(mapWith(madeUpCounts), const Size(411, 520))), [
        'calmPiano 96.3 352.8 79.4 12',
        'stringsAndOrchestra 166.3 466.3 39.7 6',
        'filmAndGame 245.0 365.2 55.6 11',
        'ambientAndDrifting 115.4 212.8 47.6 8',
        'softBallads 190.8 93.4 79.4 12',
        'jazzAndAcoustic 220.5 248.5 47.6 8',
        'brightPop 325.8 157.0 55.6 11',
        'danceBeats 338.6 281.7 55.6 11',
        'loudRock 324.9 440.1 39.7 6',
      ]);
      const uneven = [0, 3, 0, 700, 41, 0, 9, 260, 1];
      expect(_placesOf(TownScene.of(mapWith(uneven), const Size(320, 480))), [
        'stringsAndOrchestra 73.4 362.8 36.0 3',
        'ambientAndDrifting 119.9 180.2 105.9 12',
        'softBallads 214.5 50.0 36.0 5',
        'brightPop 270.0 122.2 36.0 5',
        'danceBeats 231.9 344.7 74.1 12',
        'loudRock 134.8 430.0 36.0 1',
      ]);
    });

    test('200 made-up towns, to the last house, road and tree', () {
      final random = SeededRandom(3);
      for (var round = 0; round < 200; round++) {
        final counts = [
          for (final _ in MapKind.nine) random.next() < 0.2 ? 0 : (random.next() * 900).round(),
        ];
        final box = Size(320 + random.next() * 480, 300 + random.next() * 500);
        final now = TownScene.of(mapWith(counts), box).layout;
        // The nine alone, with the numbers a layout has without parts.
        final before = layoutTown(
          songCounts: counts,
          seeds: [for (final kind in MapKind.nine) stableHash(kind.name)],
          box: box,
        );
        final reason = '$counts in $box';
        expect(now.places, hasLength(before.places.length), reason: reason);
        for (final (i, place) in now.places.indexed) {
          final old = before.places[i];
          expect(
            (place.index, place.centre, place.radius, place.square),
            (old.index, old.centre, old.radius, old.square),
            reason: reason,
          );
          expect(place.houses, old.houses, reason: reason);
          expect(place.outline(), old.outline(), reason: reason);
        }
        expect(
          [for (final road in now.roads) (road.from, road.bend, road.to)],
          [for (final road in before.roads) (road.from, road.bend, road.to)],
          reason: reason,
        );
        expect(now.trees, before.trees, reason: reason);
      }
    });
  });

  test('every kind and part has a home of its own; a part is nearest to its own kind', () {
    final homes = [for (final (:x, :y) in mapTownTuning.homes) Offset(x, y)];
    expect(homes, hasLength(MapKind.values.length));
    for (final (i, home) in homes.indexed) {
      for (final other in homes.skip(i + 1)) {
        expect((home - other).distance, greaterThan(0.01), reason: MapKind.values[i].name);
      }
      expect(home.dx > 0 && home.dx < 1 && home.dy > 0 && home.dy < 1, isTrue);
      final nearest = MapKind.nine.reduce(
        (a, b) => (homes[a.index] - home).distance <= (homes[b.index] - home).distance ? a : b,
      );
      expect(nearest, MapKind.values[i].base);
    }
  });

  test('a part gets a place beside the others, and a tap finds it', () {
    final scene = TownScene.of(
      const MusicMap(
        songIdsByKind: {
          MapKind.softBallads: [1, 2, 3],
          MapKind.loudRock: [4, 5],
          MapKind.kpopBallads: [6, 7, 8, 9],
          MapKind.heavyMetal: [10],
        },
        notYetSongIds: [],
        mixSongIds: [],
      ),
      const Size(411, 520),
    );
    expect(scene.neighbourhoods.map((n) => n.kind), [
      MapKind.softBallads,
      MapKind.loudRock,
      MapKind.kpopBallads,
      MapKind.heavyMetal,
    ]);
    for (final n in scene.neighbourhoods) {
      expect(scene.kindAt(n.place.centre), n.kind);
    }
  });

  test('a full town fits on a narrow phone: no patch or house covers another or leaves', () {
    expect(_fullTown, hasLength(const MusicMapTuning().mostNeighbourhoods));
    for (final box in const [Size(320, 280), Size(360, 280), Size(320, 480)]) {
      for (final map in _fullTowns()) {
        final layout = TownScene.of(map, box).layout;
        final reason = '$box: ${map.songIdsByKind.keys}';
        expect(layout.places, hasLength(_fullTown.length), reason: reason);
        final outlines = [for (final place in layout.places) place.outline()];
        final buildings = [
          for (final place in layout.places) ...[place.square, ...place.houses],
        ];
        for (final (i, outline) in outlines.indexed) {
          expect(outline.every((Offset.zero & box).contains), isTrue, reason: reason);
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

  // In a lower town they can pass its top: rarely at 480, nearly always at 280.
  test('the signs of a full town keep apart and inside a town 560 high', () {
    final styles = AppTextStyles.standard();
    for (final box in const [Size(320, 560), Size(360, 560)]) {
      for (final map in _fullTowns()) {
        final signs = layoutTownSigns(
          scene: TownScene.of(map, box),
          texts: [
            for (final kind in biggestFirst(map))
              (
                kind: kind,
                name: mapKindName(AppLocalizationsEn(), kind),
                songs: AppLocalizationsEn().mapSongs(map.songIdsOf(kind).length),
              ),
          ],
          width: box.width,
          height: box.height,
          nameStyle: styles.mapSignName,
          songsStyle: styles.mapSignSongs,
          textScaler: TextScaler.noScaling,
        );
        final reason = '$box: ${map.songIdsByKind.keys}';
        expect(signs, hasLength(_fullTown.length), reason: reason);
        for (final (i, sign) in signs.indexed) {
          expect(sign.showsSongs, isTrue, reason: reason);
          expect(
            (Offset.zero & box).expandToInclude(sign.board),
            Offset.zero & box,
            reason: reason,
          );
          expect(
            signs.skip(i + 1).any((other) => sign.board.overlaps(other.board)),
            isFalse,
            reason: reason,
          );
        }
      }
    }
  });

  test('a part and its sign are painted in the colours of its kind', () {
    final colors = MapColors.from(ColorScheme.fromSeed(seedColor: Colors.teal));
    const box = Size(411, 520);
    for (final part in [MapKind.kpopBallads, MapKind.heavyMetal, MapKind.rockAndRoll]) {
      final own = colors.neighbourhoods[part.base.index];
      final scene = TownScene.of(
        MusicMap(
          songIdsByKind: {
            part: const [1, 2, 3],
          },
          notYetSongIds: const [],
          mixSongIds: const [],
        ),
        box,
      );
      final signs = layoutTownSigns(
        scene: scene,
        texts: [(kind: part, name: part.name, songs: '3 songs')],
        width: box.width,
        height: box.height,
        nameStyle: const TextStyle(fontSize: 12),
        songsStyle: const TextStyle(fontSize: 11),
        textScaler: TextScaler.noScaling,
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
