import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/music_map.dart';
import 'package:music_player/features/music_map/town/town_height.dart';

import '../../../core/ui_test_kit.dart';
import 'town_test_kit.dart';

/// The least of a patch that shows over its own sign.
const _leastStrip = 12.0;

/// The width of the town and the room for it: phones upright, and one on its side beside the bar.
const _rooms = [Size(320, 400), Size(360, 460), Size(412, 560), Size(456, 280)];

/// More towns: `--dart-define=TOWN_SEEDS=6`. Their numbers: `--dart-define=TOWN_NUMBERS=true`.
const _seeds = int.fromEnvironment('TOWN_SEEDS', defaultValue: 1);
const _printsNumbers = bool.fromEnvironment('TOWN_NUMBERS');

enum _Names { any, long, short }

/// A made-up town with [places] neighbourhoods.
MusicMap _map(int places, _Names names, int seed) {
  final random = Random(100 * places + seed);
  final byLength = [...everyKind]..sort((a, b) => a.name.length.compareTo(b.name.length));
  final some = switch (names) {
    _Names.any => byLength,
    _Names.long => byLength.sublist(byLength.length - 2 * places),
    _Names.short => byLength.sublist(0, 2 * places),
  }..shuffle(random);
  int songs() =>
      random.nextInt(4) == 0 ? 1 + random.nextInt(3) : 1 + exp(random.nextDouble() * 6).round();
  return MusicMap(
    songIdsByKind: {
      for (final (i, kind) in some.take(places).indexed)
        kind: [for (var n = songs(); n > 0; n--) 1000 * i + n],
    },
    notYetSongIds: const [],
    mixSongIds: const [],
  );
}

/// Up to 12 stops, some of them more than once.
List<MapKind> _stops(MusicMap map, int seed) {
  final kinds = [...map.songIdsByKind.keys]..shuffle(Random(seed));
  final some = kinds.take(6).toList();
  return [...some, ...some.take(3), ...some.take(2), some.first];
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
List<String> _faults(TownWithSigns town) {
  final (:scene, :signs, :size) = town;
  final page = Offset.zero & size;
  final outlines = {for (final n in scene.neighbourhoods) n.kind: n.place.outline()};
  final parts = [
    for (final sign in signs) [sign.board, ?sign.numbersBoard],
  ];
  final faults = <String>[];
  for (final (i, sign) in signs.indexed) {
    final name = sign.kind.tag;
    final n = scene.neighbourhoods.firstWhere((n) => n.kind == sign.kind);
    final own = outlines[sign.kind]!;
    for (final part in parts[i]) {
      if (page.expandToInclude(part.deflate(0.01)) != page) faults.add('$name: sign off the page');
      for (final MapEntry(key: kind, value: outline) in outlines.entries) {
        if (kind != sign.kind && outlinesTouch(_edge(part), outline)) {
          faults.add('$name: sign over ${kind.tag}');
        }
      }
      if (parts.skip(i + 1).any((other) => other.any(part.overlaps))) {
        faults.add('$name: sign over a sign');
      }
      for (final tree in scene.layout.trees) {
        final crown = Rect.fromCircle(center: tree.centre, radius: tree.radius);
        if (part.overlaps(crown)) faults.add('$name: tree on the sign');
      }
    }
    if (sign.board.top - own.map((p) => p.dy).reduce(min) < _leastStrip) {
      faults.add('$name: hidden by its sign');
    }
    if (!outlinesTouch(_edge(sign.board), own)) faults.add('$name: apart from its sign');
    if (n.houses.any((house) => house.box.overlaps(sign.board))) {
      faults.add('$name: sign over a house');
    }
  }
  return faults;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAppFonts);

  for (final scale in const [1.0, largestSignScale]) {
    test('no sign covers a neighbour, a sign or a house, at ${scale}x', () {
      for (final places in const [1, 2, 5, 9, 12, 14, 19, 24]) {
        final times = <int>[];
        final houses = <double>[];
        final heights = [for (final _ in _rooms) <double>[]];
        for (final (r, room) in _rooms.indexed) {
          for (final names in _Names.values) {
            for (var seed = 0; seed < _seeds; seed++) {
              final map = _map(places, names, seed);
              for (final stops in [const <MapKind>[], _stops(map, seed)]) {
                final watch = Stopwatch()..start();
                final town = townOf(map, room, textScale: scale, stops: stops);
                times.add(watch.elapsedMicroseconds);
                heights[r].add(town.size.height);
                houses.addAll([
                  for (final n in town.scene.neighbourhoods)
                    for (final house in n.houses) house.box.width,
                ]);
                expect(
                  _faults(town),
                  isEmpty,
                  reason: '$places places in $room, ${names.name} names, seed $seed, $stops',
                );
              }
            }
          }
        }
        if (!_printsNumbers) continue;
        double at(List<num> all, double part) =>
            (all..sort())[(all.length * part).floor()].toDouble();
        // ignore: avoid_print
        print(
          'x$scale, $places places: ${at(times, 0.5) / 1000} ms, 95% ${at(times, 0.95) / 1000} ms; '
          'heights ${[for (final h in heights) at(h, 0.5).round()]}; '
          'houses from ${houses.reduce(min).toStringAsFixed(1)}, 5% ${at(houses, 0.05).toStringAsFixed(1)}, '
          'half ${at(houses, 0.5).toStringAsFixed(1)}',
        );
      }
    });
  }
}
