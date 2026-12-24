import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/features/music_map/town/town_scene.dart';

import '../../../data/music_map/map_test_kit.dart';
import 'town_test_kit.dart';

void main() {
  const box = Size(411, 520);

  test('smoke rises in the three biggest neighbourhoods at most', () {
    final scene = townOf(mapWith(madeUpCounts), box).scene;
    final smoking = {
      for (final n in scene.neighbourhoods)
        if (n.houses.any((h) => h.smokes)) n.kind,
    };
    expect(smoking, isNotEmpty);
    expect({MapKind('Latin'), MapKind('Classical'), MapKind('Pop')}.containsAll(smoking), isTrue);
  });

  test('the same songs give the same houses, near ones last', () {
    final first = townOf(mapWith(madeUpCounts), box).scene;
    final second = townOf(mapWith(madeUpCounts), box).scene;
    for (final (i, n) in first.neighbourhoods.indexed) {
      final other = second.neighbourhoods[i];
      expect([for (final h in n.houses) h.box], [for (final h in other.houses) h.box]);
      expect([for (final h in n.houses) h.windows], [for (final h in other.houses) h.windows]);
      final depths = [for (final h in n.houses) h.box.center.dy];
      expect(depths, [...depths]..sort());
    }
  });

  test('a tap in the middle of a patch finds it, a tap on the corner of the page nothing', () {
    final scene = townOf(mapWith(madeUpCounts), box).scene;
    expect(scene.neighbourhoods, hasLength(nineGenres.length));
    for (final n in scene.neighbourhoods) {
      expect(scene.kindAt(n.place.centre), n.kind);
    }
    expect(scene.kindAt(Offset.zero), isNull);
  });

  test('a small patch can be hit within 48 dp', () {
    final scene = townOf(
      mapWith([900, 1, 900, 1, 900, 1, 900, 1, 900]),
      const Size(320, 302),
    ).scene;
    final small = scene.neighbourhoods.where((n) => n.place.radiusY < 23);
    expect(small, isNotEmpty);
    for (final n in small) {
      expect(n.tapArea.shortestSide, greaterThan(47.99));
      // A finger just beside the patch, where no other patch is.
      expect(scene.kindAt(n.place.centre + Offset(0, n.place.radiusY + 0.5)), n.kind);
    }
  });

  test('biggest first', () {
    expect(biggestFirst(mapWith(madeUpCounts)).take(3), [
      MapKind('Latin'),
      MapKind('Classical'),
      MapKind('Pop'),
    ]);
  });
}
