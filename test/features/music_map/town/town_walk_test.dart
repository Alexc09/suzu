import 'dart:math';
import 'dart:ui' show Offset, Rect, Size;

import 'package:flutter/material.dart' show TextScaler;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/core/theme/app_typography.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/music_map.dart';
import 'package:music_player/features/music_map/map_kind_names.dart';
import 'package:music_player/features/music_map/town/town_height.dart';
import 'package:music_player/features/music_map/town/town_scene.dart';
import 'package:music_player/features/music_map/town/town_signs.dart';
import 'package:music_player/features/music_map/town/town_walk.dart';

import '../../../core/ui_test_kit.dart';
import 'town_test_kit.dart';

const _box = Size(360, 420);
const _jazz = MapKind('Jazz');
const _pop = MapKind('Pop');
const _rock = MapKind('Rock');

List<TownSign> _signs(MusicMap map, Size box, List<MapKind> stops, {double scale = 1}) {
  final styles = AppTextStyles.standard();
  final numbers = walkNumbers(stops);
  return layoutTownSigns(
    scene: TownScene.of(map, box),
    texts: [
      for (final kind in biggestFirst(map))
        (
          kind: kind,
          name: mapKindName(AppLocalizationsEn(), kind),
          songs: AppLocalizationsEn().mapSongs(map.songIdsOf(kind).length),
          numbers: numbers[kind] == null ? null : walkNumbersOnSign(numbers[kind]!),
        ),
    ],
    width: box.width,
    height: box.height,
    nameStyle: styles.mapSignName,
    songsStyle: styles.mapSignSongs,
    numbersStyle: styles.mapSignNumbers,
    textScaler: TextScaler.linear(scale),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAppFonts);

  test('a sign has the numbers of its stops, and room for three', () {
    expect(walkNumbers(const [_jazz, _pop, _rock, _pop]), {
      _jazz: [1],
      _pop: [2, 4],
      _rock: [3],
    });
    expect(walkNumbersOnSign(const [1]), '1');
    expect(walkNumbersOnSign(const [2, 4]), '2 · 4');
    expect(walkNumbersOnSign(const [1, 3, 5]), '1 · 3 · 5');
    expect(walkNumbersOnSign(const [1, 3, 5, 7]), '1 · 3 · 5 · …');
  });

  test('the line goes from square to square in the order of the stops', () {
    final scene = TownScene.of(mapWith(madeUpCounts), _box);
    Offset square(MapKind kind) =>
        scene.neighbourhoods.firstWhere((n) => n.kind == kind).place.square.center;
    final walk = TownWalk.over(scene, const [_jazz, _pop, _jazz, _rock], _box, const []);
    expect(walk.legs.map((leg) => (leg.from, leg.to)), [
      (square(_jazz), square(_pop)),
      (square(_pop), square(_jazz)),
      (square(_jazz), square(_rock)),
    ]);
    // There and back are two lines side by side, with an arrow each.
    final apart = (walk.arrows[0].middle - walk.arrows[1].middle).distance;
    expect(apart, greaterThan((square(_jazz) - square(_pop)).distance * 0.1));
    expect(walk.onWalk.map((n) => n.kind), unorderedEquals([_jazz, _pop, _rock]));
    expect(walk.offWalk, hasLength(madeUpCounts.length - 3));
  });

  test('a stop whose neighbourhood is not in the town is left out of the line', () {
    final scene = TownScene.of(mapWith(madeUpCounts), _box);
    final walk = TownWalk.over(
      scene,
      const [_jazz, MapKind('Reggae'), _jazz, _rock],
      _box,
      const [],
    );
    expect(walk.legs, hasLength(1));
  });

  test('the line never leaves the town, on the longest ways through a full one', () {
    for (final map in fullTowns().take(30)) {
      const box = Size(360, 780);
      final scene = TownScene.of(map, box);
      final kinds = scene.neighbourhoods.map((n) => n.kind).toList();
      for (final from in kinds) {
        final walk = TownWalk.over(
          scene,
          [
            for (final to in kinds)
              if (to != from) ...[from, to],
          ],
          box,
          const [],
        );
        for (final (:from, :bend, :to) in walk.legs) {
          for (var t = 0.0; t <= 1; t += 0.05) {
            final at = from * ((1 - t) * (1 - t)) + bend * (2 * t * (1 - t)) + to * (t * t);
            expect((Offset.zero & box).deflate(4.5).contains(at), isTrue, reason: '$at');
          }
        }
      }
    }
  });

  test('points along a line are one step apart, also round its corners', () {
    expect(pointsAlong(const [], 3), isEmpty);
    expect(pointsAlong(const [Offset(5, 5)], 3), const [Offset(5, 5)]);
    expect(pointsAlong(const [Offset.zero, Offset(2, 0)], 3), const [Offset.zero]);
    // 4 to the right, then down: the second step ends 2 below the corner.
    expect(pointsAlong(const [Offset.zero, Offset(4, 0), Offset(4, 5)], 3), const [
      Offset.zero,
      Offset(3, 0),
      Offset(4, 2),
      Offset(4, 5),
    ]);
  });

  group('the arrow of a line', () {
    const line = [Offset.zero, Offset(300, 0)];
    Rect board(double left, double right) => Rect.fromLTRB(left, -10, right, 10);

    test('is in the middle and points the way of the line', () {
      final there = arrowOn(line, const [])!;
      expect(there.middle.dx, closeTo(150, 3));
      expect(there.direction, 0);
      final back = arrowOn([...line.reversed], const [])!;
      expect(back.middle.dx, closeTo(150, 3));
      expect(back.direction.abs(), closeTo(pi, 0.001));
    });

    test('is in the middle of the longest stretch between boards', () {
      double at(List<Rect> boards) => arrowOn(line, boards)!.middle.dx;
      expect(at([board(100, 220)]), closeTo(50, 3));
      expect(at([board(80, 200)]), closeTo(250, 3));
      expect(at([board(-10, 60), board(200, 310)]), closeTo(130, 3));
    });

    test('is not there without room for it', () {
      expect(arrowOn(line, [board(-10, 310)]), isNull);
      // Two steps of 3 are free, then three.
      expect(arrowOn(line, [board(5, 310)]), isNull);
      expect(arrowOn(line, [board(8, 310)]), isNotNull);
      expect(arrowOn(const [Offset(5, 5)], const []), isNull);
      expect(arrowOn(const [], const []), isNull);
    });
  });

  test('an arrow is in the middle of a free leg, beside a sign, and not on a covered leg', () {
    var (moved, none) = (0, 0);
    final map = fullTowns().first;
    // Big words in a low town cover whole legs.
    for (final (box, scale) in const [(Size(360, 780), 1.0), (Size(320, 340), 2.0)]) {
      final scene = TownScene.of(map, box);
      final kinds = scene.neighbourhoods.map((n) => n.kind).toList();
      for (final (i, from) in kinds.indexed) {
        for (final to in kinds.skip(i + 1)) {
          final stops = [from, to];
          final free = TownWalk.over(scene, stops, box, const []);
          final leg = free.legs.single;
          Offset at(double t) =>
              leg.from * ((1 - t) * (1 - t)) + leg.bend * (2 * t * (1 - t)) + leg.to * (t * t);
          final middle = at(0.5);
          expect((free.arrows.single.middle - middle).distance, lessThan(4));

          final signs = _signs(map, box, stops, scale: scale);
          bool isCovered(Offset point) => signs.any((sign) => sign.contains(point));
          final arrow = TownWalk.over(scene, stops, box, signs).arrows.singleOrNull;
          if (arrow != null) {
            expect(isCovered(arrow.middle), isFalse);
            if (isCovered(middle)) moved++;
          }
          if ([for (var t = 0.0; t <= 1; t += 0.01) at(t)].every(isCovered)) {
            expect(arrow, isNull);
            none++;
          }
        }
      }
    }
    expect(moved, greaterThan(10));
    expect(none, greaterThan(0));
  });

  test('in a full town numbers lie on no other sign and stay in the town', () {
    for (final (width, scale) in const [(320.0, 1.0), (360.0, 1.0), (360.0, 1.3)]) {
      final box = Size(width, leastTownHeight(places: 24, width: width, growth: signGrowth(scale)));
      final page = Offset.zero & box;
      for (final (round, map) in fullTowns().indexed) {
        final kinds = [...map.songIdsByKind.keys]..shuffle(Random(round));
        final stops = [...kinds.take(7), kinds[0], kinds[2], kinds[0]];
        final signs = _signs(map, box, stops, scale: scale);
        expect(signs.where((sign) => sign.isOnWalk), hasLength(7));
        expect(signs.every((sign) => sign.showsSongs), isTrue, reason: '$box $round');
        for (final (i, sign) in signs.indexed) {
          final own = [sign.board, ?sign.numbersBoard];
          for (final part in own) {
            expect(page.expandToInclude(part.deflate(0.01)), page);
            for (final other in signs.skip(i + 1)) {
              for (final otherPart in [other.board, ?other.numbersBoard]) {
                expect(part.deflate(0.01).overlaps(otherPart), isFalse, reason: '$box $round');
              }
            }
          }
        }
      }
    }
  });

  test('a new walk leaves signs where they hang when their numbers touch nothing', () {
    final map = mapWith(const [60, 60, 60]);
    final before = _signs(map, _box, const []);
    final signs = _signs(map, _box, map.songIdsByKind.keys.take(2).toList());
    expect(signs.map((sign) => sign.board), before.map((sign) => sign.board));
    final numbered = signs.firstWhere((sign) => sign.isOnWalk);
    expect(numbered.numbersBoard!.top, lessThan(numbered.board.top));
    expect(numbered.contains(numbered.numbersBoard!.center), isTrue);
  });
}
