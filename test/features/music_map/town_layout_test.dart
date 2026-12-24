import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/music_map/layout/stable_random.dart';
import 'package:music_player/features/music_map/layout/town_layout.dart';
import 'package:music_player/features/music_map/layout/town_plots.dart';

import '../../data/music_map/map_test_kit.dart';
import 'town/town_test_kit.dart';

const _boxes = [
  Size(320, 480),
  Size(360, 640),
  Size(411, 800),
  Size(800, 360),
  // What is left of them between the note at the top and the bar at the bottom.
  Size(320, 302),
  Size(411, 622),
  Size(800, 240),
];
const _songs = [120, 45, 300, 80, 610, 95, 1400, 260, 730];

TownLayout _town(List<int> songs, Size room) => layoutTown(
  orders: [
    for (final (i, count) in songs.indexed)
      PlotOrder(
        kind: nineGenres[i],
        songs: count,
        sign: Size(i.isEven ? 76 : 120, i % 3 == 0 ? 52 : 37),
        numbers: const Size(56, 20),
      ),
  ],
  width: room.width,
  room: room.height,
);

/// Made-up libraries with [kinds] neighbourhoods: uneven, all the same, and one big one.
Iterable<List<int>> _libraries(int kinds) sync* {
  final random = SeededRandom(kinds);
  for (var i = 0; i < 12; i++) {
    // Which of the nine have songs changes from library to library.
    final filled = [for (var k = 0; k < 9; k++) (k * 5 + i * 2) % 9 < kinds];
    yield [
      for (final (k, on) in filled.indexed)
        !on
            ? 0
            : switch (i % 3) {
                0 => 1 + (random.next() * 900).round(),
                1 => 200,
                _ => k == filled.indexOf(true) ? 5000 : 1 + k,
              },
    ];
  }
}

List<Offset> _edge(Rect r) => [
  for (var t = 0.0; t < 1; t += 0.125) ...[
    Offset.lerp(r.topLeft, r.topRight, t)!,
    Offset.lerp(r.topRight, r.bottomRight, t)!,
    Offset.lerp(r.bottomRight, r.bottomLeft, t)!,
    Offset.lerp(r.bottomLeft, r.topLeft, t)!,
  ],
];

List<double> _numbers(TownLayout town) => [
  for (final p in town.places) ...[
    p.centre.dx,
    p.centre.dy,
    p.radius,
    for (final h in [p.square, ...p.houses]) ...[h.left, h.top, h.width],
    for (final o in p.outline()) ...[o.dx, o.dy],
  ],
  for (final r in town.roads) ...[r.from.dx, r.bend.dx, r.bend.dy, r.to.dy],
  for (final t in town.trees) ...[t.centre.dx, t.centre.dy, t.radius],
];

void main() {
  test('the chance numbers are the ones of the drawing', () {
    final small = SeededRandom(11);
    final big = SeededRandom(3000000000);
    expect(
      [small.next(), small.next(), small.next()],
      [0.5115870486479253, 0.5299464082345366, 0.6081185641232878],
    );
    expect([big.next(), big.next()], [0.7568875285796821, 0.3733226382173598]);
    expect([stableHash('abc'), stableHash('town-1')], [440920331, 873050027]);
  });

  for (final box in _boxes) {
    test('nothing overlaps or leaves a box of ${box.width} × ${box.height}', () {
      var leastRadius = double.infinity;
      for (var kinds = 1; kinds <= 9; kinds++) {
        for (final songs in _libraries(kinds)) {
          final town = _town(songs, box);
          final screen = Rect.fromLTWH(0, 0, box.width, town.height);
          final why = '$songs';
          expect(town.places, hasLength(kinds), reason: why);
          expect(town.roads, hasLength(kinds - 1), reason: why);
          final outlines = [for (final p in town.places) p.outline()];
          for (final (i, p) in town.places.indexed) {
            leastRadius = math.min(leastRadius, p.radiusY);
            expect(
              p.houses.length,
              inInclusiveRange(1, math.min(12, songs[nineGenres.indexOf(p.kind)])),
            );
            expect(outlines[i].every(screen.contains), isTrue, reason: 'patch leaves: $why');
            final buildings = [p.square, ...p.houses];
            for (final (b, building) in buildings.indexed) {
              expect(screen.expandToInclude(building), screen, reason: 'house leaves: $why');
              expect(buildings.skip(b + 1).any(building.overlaps), isFalse, reason: why);
            }
            for (var k = 0; k < outlines.length; k++) {
              if (k == i) continue;
              if (k > i) {
                expect(outlinesTouch(outlines[i], outlines[k]), isFalse, reason: 'patches: $why');
              }
              expect(
                buildings.any((b) => outlinesTouch(_edge(b), outlines[k])),
                isFalse,
                reason: 'house on another patch: $why',
              );
            }
          }
          for (final road in town.roads) {
            for (var t = 0.0; t <= 1; t += 0.05) {
              expect(screen.contains(road.at(t)), isTrue, reason: 'road leaves: $why');
            }
          }
          for (final (i, tree) in town.trees.indexed) {
            final crown = Rect.fromCircle(center: tree.centre, radius: tree.radius);
            expect(screen.expandToInclude(crown), screen, reason: 'tree leaves: $why');
            final edge = [
              for (var a = 0; a < 16; a++)
                tree.centre + Offset.fromDirection(a / 16 * 2 * math.pi, tree.radius),
            ];
            expect(
              town.places.any((p) => p.sign.overlaps(crown) || p.numbers.overlaps(crown)),
              isFalse,
              reason: 'tree on a sign: $why',
            );
            expect(
              outlines.any((o) => outlinesTouch(edge, o)),
              isFalse,
              reason: 'tree on patch: $why',
            );
            for (final other in town.trees.skip(i + 1)) {
              expect(
                (other.centre - tree.centre).distance,
                greaterThan(other.radius + tree.radius),
              );
            }
            for (final road in town.roads) {
              for (var t = 0.0; t <= 1; t += 0.02) {
                expect((road.at(t) - tree.centre).distance, greaterThan(tree.radius), reason: why);
              }
            }
          }
        }
      }
      printOnFailure('smallest half height of a patch: $leastRadius');
    });
  }

  test('the same input gives the same town', () {
    for (final box in _boxes) {
      expect(_numbers(_town(_songs, box)), _numbers(_town(_songs, box)));
    }
  });

  test('1% more songs moves nothing', () {
    final more = [for (final n in _songs) (n * 1.01).round()];
    expect(more, isNot(_songs));
    for (final box in _boxes) {
      expect(_numbers(_town(more, box)), _numbers(_town(_songs, box)));
      for (var i = 0; i < 9; i++) {
        final one = [..._songs]..[i] = more[i];
        expect(_numbers(_town(one, box)), _numbers(_town(_songs, box)), reason: 'only $i');
      }
    }
  });

  test('one or two neighbourhoods stand in the middle with their signs', () {
    for (final box in _boxes) {
      for (final songs in [
        [200, 0, 0, 0, 0, 0, 0, 0, 0],
        [200, 200, 0, 0, 0, 0, 0, 0, 0],
      ]) {
        final around = _town(songs, box).places
            .map(
              (p) => Rect.fromCenter(
                center: p.centre,
                width: p.radius * 2 * 1.08,
                height: p.radiusY * 2 * 1.08,
              ).expandToInclude(p.sign).expandToInclude(p.numbers),
            )
            .reduce((a, b) => a.expandToInclude(b));
        expect((around.center - box.center(Offset.zero)).distance, lessThan(0.01));
      }
    }
  });

  test('a library without songs, or a page without width, gives an empty town', () {
    expect(_town(List.filled(9, 0), _boxes.first).places, isEmpty);
    expect(_town(_songs, const Size(0, 400)).places, isEmpty);
  });
}
