import 'dart:math';
import 'dart:ui' show Offset, Rect, Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/features/music_map/town/town_walk.dart';

import '../../../core/ui_test_kit.dart';
import 'town_test_kit.dart';

const _box = Size(360, 420);
const _jazz = MapKind('Jazz');
const _pop = MapKind('Pop');
const _rock = MapKind('Rock');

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
    final scene = townOf(mapWith(madeUpCounts), _box).scene;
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
    final scene = townOf(mapWith(madeUpCounts), _box).scene;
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
      final (:scene, signs: _, size: box) = townOf(map, const Size(360, 780));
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

  test('an arrow is in the middle of a free leg, and never on a sign', () {
    var moved = 0;
    final map = fullTowns().first;
    for (final (room, scale) in const [(Size(360, 780), 1.0), (Size(320, 340), 2.0)]) {
      final (:scene, signs: _, size: box) = townOf(map, room, textScale: scale);
      final kinds = scene.neighbourhoods.map((n) => n.kind).toList();
      for (final (i, from) in kinds.indexed) {
        for (final to in kinds.skip(i + 1)) {
          final stops = [from, to];
          final free = TownWalk.over(scene, stops, box, const []);
          final leg = free.legs.single;
          Offset at(double t) =>
              leg.from * ((1 - t) * (1 - t)) + leg.bend * (2 * t * (1 - t)) + leg.to * (t * t);
          final middle = at(0.5);
          expect((free.arrows.single.middle - middle).distance, lessThan(6));

          final signs = townOf(map, room, textScale: scale, stops: stops).signs;
          bool isCovered(Offset point) => signs.any((sign) => sign.contains(point));
          final arrow = TownWalk.over(scene, stops, box, signs).arrows.singleOrNull;
          if (arrow != null) {
            expect(isCovered(arrow.middle), isFalse);
            if (isCovered(middle)) moved++;
          }
        }
      }
    }
    expect(moved, greaterThan(10));
  });

  test('numbers too long for their room are cut to it: the first stays', () {
    const stops = [_jazz, _pop, _jazz, _pop, _jazz, _rock, _jazz, _rock, _pop, _rock, _pop, _rock];
    final town = townOf(mapWith(madeUpCounts), _box, stops: stops);
    for (final sign in town.signs.where((sign) => sign.isOnWalk)) {
      final place = town.scene.neighbourhoods.firstWhere((n) => n.kind == sign.kind).place;
      final board = sign.numbersBoard!;
      expect(board.width, lessThanOrEqualTo(place.numbers.width + 0.01));
      expect(board.top, closeTo(place.numbers.top, 0.01));
      expect(sign.numbersWords, endsWith('…'));
      expect(sign.numbersWords, startsWith('${stops.indexOf(sign.kind) + 1} · '));
    }
  });

  test('a new walk moves no sign', () {
    for (final map in [mapWith(madeUpCounts), fullTowns().first]) {
      final before = townOf(map, _box).signs;
      final signs = townOf(map, _box, stops: [...map.songIdsByKind.keys.take(5)]).signs;
      expect(signs.map((sign) => sign.board), before.map((sign) => sign.board));
      final numbered = signs.firstWhere((sign) => sign.isOnWalk);
      expect(numbered.numbersBoard!.top, lessThan(numbered.board.top));
      expect(numbered.contains(numbered.numbersBoard!.center), isTrue);
    }
  });
}
