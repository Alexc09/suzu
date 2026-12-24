import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/features/music_map/layout/patch_shape.dart';
import 'package:music_player/features/music_map/layout/town_layout.dart';
import 'package:music_player/features/music_map/layout/walk_line.dart';

const _piano = MapKind.calmPiano;
const _jazz = MapKind.jazzAndAcoustic;
const _pop = MapKind.brightPop;

TownPlace _oval(MapKind kind, Offset centre, double radius) => TownPlace(
  index: kind.index,
  centre: centre,
  radius: radius,
  radiusY: radius * 0.84,
  shape: PatchShape.seeded(1, wobble: 0),
  square: Rect.zero,
  houses: const [],
);

/// Left a big oval, in the middle a small one, right a big one.
final _town = TownLayout(
  places: [
    _oval(_piano, const Offset(100, 100), 50),
    _oval(_jazz, const Offset(200, 100), 10),
    _oval(_pop, const Offset(300, 100), 50),
  ],
  roads: const [],
  trees: const [],
);

List<MapKind> _stops(List<Offset> points, {int most = 20}) =>
    stopsAlongLine(points, _town, mostStops: most);

void main() {
  group('stopsAlongLine', () {
    test('a line that starts inside a neighbourhood starts there', () {
      expect(_stops(const [Offset(100, 100)]), [_piano]);
      expect(_stops(const [Offset(100, 100), Offset(120, 100), Offset(300, 100)]), [
        _piano,
        _jazz,
        _pop,
      ]);
    });

    test('one fast piece over all three finds the small one, in the order of the finger', () {
      const left = Offset(20, 100);
      const right = Offset(380, 100);
      expect(_stops(const [left, right]), [_piano, _jazz, _pop]);
      expect(_stops(const [right, left]), [_pop, _jazz, _piano]);
    });

    test('a line beside the ovals has no stops, also when it points at one', () {
      expect(_stops(const [Offset(20, 160), Offset(380, 160)]), isEmpty);
      expect(_stops(const [Offset(180, 20), Offset(180, 60)]), isEmpty);
      expect(_stops(const [Offset(200, 80), Offset(200, 20)]), isEmpty);
    });

    test('an oval is flatter than it is wide', () {
      // 45 beside the middle is inside, 45 below it is not.
      expect(_stops(const [Offset(145, 100)]), [_piano]);
      expect(_stops(const [Offset(100, 145)]), isEmpty);
    });

    test('leaving and coming back adds nothing; by way of another one it does', () {
      const inside = Offset(100, 100);
      const outside = Offset(100, 20);
      expect(_stops(const [inside, outside, inside]), [_piano]);
      expect(_stops(const [inside, Offset(200, 100), inside]), [_piano, _jazz, _piano]);
    });

    test('stops after the most are ignored', () {
      final zigzag = [for (var i = 0; i < 30; i++) Offset(i.isEven ? 100 : 200, 100)];
      expect(_stops(zigzag), hasLength(20));
      expect(_stops(zigzag, most: 3), [_piano, _jazz, _piano]);
    });

    test('a real town: a line over its nine squares stops at each', () {
      final town = layoutTown(
        songCounts: const [120, 45, 300, 80, 610, 95, 1400, 260, 730],
        seeds: List.generate(9, (i) => i),
        box: const Size(411, 622),
      );
      final line = [for (final place in town.places) place.centre];
      final stops = stopsAlongLine(line, town, mostStops: 100);
      expect(stops.toSet(), MapKind.values.toSet());
      expect(stops.first, MapKind.values[town.places.first.index]);
    });
  });

  group('WalkLine', () {
    WalkLine line({int points = 2000}) => WalkLine(_town, MusicMapTuning(walkLinePoints: points));

    test('finds the same stops point by point, and skips points nearer than 3', () {
      final drawn = line();
      expect(drawn.add(const Offset(20, 100)), isTrue);
      expect(drawn.add(const Offset(22, 100)), isFalse);
      expect(drawn.add(const Offset(23, 100)), isTrue);
      expect(drawn.stops, isEmpty);
      drawn.add(const Offset(380, 100));
      expect(drawn.points, const [Offset(20, 100), Offset(23, 100), Offset(380, 100)]);
      expect(drawn.stops, [_piano, _jazz, _pop]);
    });

    test('a long scribble stays under the limit and keeps its stops and newest point', () {
      final drawn = line(points: 100)..add(const Offset(200, 100));
      Offset point(int i) => Offset(20, 200 + i * 4);
      for (var i = 0; i < 1000; i++) {
        drawn.add(point(i));
        expect(drawn.points.length, lessThan(100));
        expect(drawn.points.last, point(i));
      }
      expect(drawn.stops, [_jazz]);
    });

    test('never more stops than a walk can have', () {
      final drawn = line();
      for (var i = 0; i < 50; i++) {
        drawn.add(Offset(i.isEven ? 100 : 200, 100));
      }
      expect(drawn.stops, hasLength(20));
    });
  });
}
