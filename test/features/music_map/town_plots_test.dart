import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/features/music_map/layout/patch_shape.dart';
import 'package:music_player/features/music_map/layout/stable_random.dart';
import 'package:music_player/features/music_map/layout/town_plots.dart';
import 'package:music_player/features/music_map/layout/town_tuning.dart';
import 'package:music_player/features/music_map/town/town_signs.dart';

import 'town/town_test_kit.dart';

/// The page's width and the room of the screen: phones upright, and one on its side.
const _pages = [Size(320, 400), Size(360, 460), Size(412, 560), Size(456, 240)];
const _seeds = int.fromEnvironment('TOWN_SEEDS', defaultValue: 4);
const _leastTop = 12.0;
const _leastGap = 4.0;
const _tuning = TownTuning();

enum _Names { short, long, any }

/// The size of a made-up sign: a name of one or two lines and the song count under it, or one low
/// line for a place with 1 or 2 songs.
Size _sign(Random random, _Names names, double text, int songs) {
  if (songs <= mostSongsOnSmallSign) {
    final letters = names == _Names.short ? 26 : 90;
    return Size(36 + random.nextInt(letters) * text, 4 + 14 * text);
  }
  final isLong = names == _Names.long || names == _Names.any && random.nextInt(3) > 0;
  if (!isLong) return Size(56 + random.nextInt(26) * text, 37 * text);
  if (random.nextInt(3) > 0) return Size(84 + random.nextInt(62) * text, 37 * text);
  return Size(80 + random.nextInt(34) * text, 52 * text);
}

List<PlotOrder> _orders(int places, _Names names, double text, int seed, {List<int>? songs}) {
  final random = Random(1000 * places + seed);
  final kinds = [...everyKind]..shuffle(random);
  PlotOrder order(MapKind kind, int songs) => PlotOrder(
    kind: kind,
    songs: songs,
    sign: _sign(random, names, text, songs),
    numbers: Size(24.0 + random.nextInt(60) * text, 20 * text),
  );
  return [
    for (var i = 0; i < places; i++)
      order(
        kinds[i],
        songs?[i] ??
            (random.nextInt(4) == 0
                ? 1 + random.nextInt(3)
                : 1 + exp(random.nextDouble() * 6).round()),
      ),
  ];
}

TownPlots _layout(List<PlotOrder> orders, Size page) =>
    layoutPlots(orders: orders, width: page.width, room: page.height);

/// The patch as the town draws it, with its uneven edge.
List<Offset> _outline(TownPlot plot) {
  final radius = plot.reach / (1 + _tuning.patchWobble);
  final shape = PatchShape.seeded(stableHash(plot.kind.tag), wobble: _tuning.patchWobble);
  return [
    for (final p in shape.outline()) plot.centre + p.scale(radius, radius * _tuning.patchHeight),
  ];
}

List<Offset> _edge(Rect r) => [
  for (var t = 0.0; t < 1; t += 0.05) ...[
    Offset.lerp(r.topLeft, r.topRight, t)!,
    Offset.lerp(r.topRight, r.bottomRight, t)!,
    Offset.lerp(r.bottomRight, r.bottomLeft, t)!,
    Offset.lerp(r.bottomLeft, r.topLeft, t)!,
  ],
];

/// Every broken rule of a town, in words.
List<String> _faults(TownPlots town, Size page) {
  final faults = <String>[];
  final outlines = [for (final p in town.plots) _outline(p)];
  final screen = Rect.fromLTWH(0, 0, page.width, town.height);
  final around = [
    for (final p in town.plots)
      Rect.fromCircle(
        center: p.centre,
        radius: p.reach,
      ).expandToInclude(p.sign).expandToInclude(p.numbers).inflate(_leastGap),
  ];
  var lowest = 0.0;
  for (final (i, p) in town.plots.indexed) {
    final name = p.kind.tag;
    final parts = [p.sign, if (!p.numbers.isEmpty) p.numbers];
    final all = [...outlines[i], for (final part in parts) ..._edge(part)];
    if (!all.every((o) => screen.inflate(0.01).contains(o))) faults.add('$name leaves the page');
    lowest = max(lowest, all.map((o) => o.dy).reduce(max));
    if (p.sign.top - outlines[i].map((o) => o.dy).reduce(min) < _leastTop) {
      faults.add('$name is hidden by its sign');
    }
    if (!outlinesTouch(_edge(p.sign), outlines[i])) faults.add('$name is apart from its sign');
    for (final (k, q) in town.plots.indexed) {
      if (k == i || !around[i].overlaps(around[k])) continue;
      for (final part in parts) {
        if (outlinesTouch(_edge(part.inflate(_leastGap)), outlines[k])) {
          faults.add('the sign of $name is over ${q.kind.tag}');
        }
        for (final other in [q.sign, if (!q.numbers.isEmpty) q.numbers]) {
          if (part.inflate(_leastGap).overlaps(other)) faults.add('signs: $name, ${q.kind.tag}');
        }
      }
      final wide = [for (final o in outlines[i]) o + (o - p.centre) * (_leastGap / p.reach)];
      if (k > i && outlinesTouch(wide, outlines[k])) faults.add('patches: $name, ${q.kind.tag}');
    }
  }
  if (town.height < page.height) faults.add('lower than the room');
  if (town.height > page.height + 0.01 && town.height > lowest + 16) {
    faults.add('higher than needed: ${town.height}, $lowest');
  }
  return faults;
}

void main() {
  for (final text in const [1.0, 1.3]) {
    test('nothing lies over a neighbour in any town, text x$text', () {
      for (final page in _pages) {
        for (var places = 1; places <= 24; places++) {
          for (final names in _Names.values) {
            for (var seed = 0; seed < _seeds; seed++) {
              final town = _layout(_orders(places, names, text, seed), page);
              expect(town.plots, hasLength(places));
              expect(_faults(town, page), isEmpty, reason: '$page $places $names $seed');
            }
          }
        }
      }
    });
  }

  for (final (name, songs) in [
    ('one place', [40]),
    ('one place with one song', [1]),
    ('two places', [90, 4]),
    ('all the same', List.filled(24, 30)),
    ('a giant and 23 tiny ones', [9000, ...List.filled(23, 1)]),
  ]) {
    test('nothing lies over a neighbour: $name', () {
      for (final page in _pages) {
        for (final names in _Names.values) {
          final town = _layout(_orders(songs.length, names, 1, 7, songs: songs), page);
          expect(town.plots, hasLength(songs.length));
          expect(_faults(town, page), isEmpty, reason: '$page $names');
        }
      }
    });
  }

  test('no places make an empty town, and one without songs is left out', () {
    const page = Size(360, 460);
    expect(_layout(const [], page).plots, isEmpty);
    expect(_layout(const [], page).height, page.height);
    expect(_layout(_orders(3, _Names.any, 1, 1, songs: [5, 0, 9]), page).plots, hasLength(2));
  });

  test('one place stands in the middle, its sign included', () {
    const page = Size(360, 460);
    final plot = _layout(_orders(1, _Names.any, 1, 1), page).plots.single;
    final around = Rect.fromCenter(
      center: plot.centre,
      width: plot.reach * 2,
      height: plot.reach * 2 * _tuning.patchHeight,
    ).expandToInclude(plot.sign);
    expect(around.center.dx, moreOrLessEquals(180));
    expect(around.center.dy, moreOrLessEquals(230));
  });

  test('the order of the places does not matter', () {
    for (final places in const [2, 9, 24]) {
      const page = Size(360, 460);
      final orders = _orders(places, _Names.any, 1, 3);
      final town = _layout(orders, page);
      final again = _layout([...orders]..shuffle(Random(5)), page);
      expect(again.height, town.height);
      for (final (i, p) in town.plots.indexed) {
        final q = again.plots[i];
        expect((q.kind, q.centre, q.reach, q.sign), (p.kind, p.centre, p.reach, p.sign));
      }
    }
  });

  test('one song more in a place moves nothing far', () {
    for (final places in const [9, 14, 24]) {
      for (var seed = 0; seed < 12; seed++) {
        const page = Size(360, 460);
        final orders = _orders(places, _Names.any, 1, seed);
        final town = _layout(orders, page);
        for (final (i, o) in orders.indexed) {
          // The third song gives it a bigger sign, which may move the places once.
          if (o.songs == mostSongsOnSmallSign) continue;
          final more = PlotOrder(
            kind: o.kind,
            songs: o.songs + 1,
            sign: o.sign,
            numbers: o.numbers,
          );
          final after = _layout([...orders]..[i] = more, page);
          for (final (k, p) in town.plots.indexed) {
            expect((after.plots[k].centre - p.centre).distance, lessThan(50));
          }
        }
      }
    }
  });

  test('more songs never make a smaller patch, and a big place is clearly bigger', () {
    for (var seed = 0; seed < 20; seed++) {
      final orders = _orders(19, _Names.any, 1, seed);
      final songs = {for (final o in orders) o.kind: o.songs};
      final plots = [..._layout(orders, const Size(360, 460)).plots]
        ..sort((a, b) => songs[a.kind]!.compareTo(songs[b.kind]!));
      final biggest = plots.last;
      for (final (i, p) in plots.indexed.skip(1)) {
        expect(p.reach, greaterThanOrEqualTo(plots[i - 1].reach));
      }
      for (final p in plots.where((p) => songs[p.kind]! * 10 <= songs[biggest.kind]!)) {
        expect(biggest.reach, greaterThan(p.reach * 1.8));
      }
    }
  });

  test('few places fit on the screen, and many use the whole width', () {
    for (var seed = 0; seed < 20; seed++) {
      const page = Size(360, 460);
      expect(_layout(_orders(5, _Names.any, 1, seed), page).height, page.height);
      final many = _layout(_orders(19, _Names.any, 1, seed), page);
      // A column of these places would be about 1900 high.
      expect(many.height, lessThan(900));
      expect(many.plots.map((p) => p.centre.dx).reduce(min), lessThan(120));
      expect(many.plots.map((p) => p.centre.dx).reduce(max), greaterThan(240));
    }
  });
}
