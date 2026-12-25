import 'dart:math';
import 'dart:ui' show Offset, Rect, Size;

import 'package:flutter/painting.dart' show TextScaler;
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/core/theme/app_typography.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/music_map.dart';
import 'package:music_player/features/music_map/map_kind_names.dart';
import 'package:music_player/features/music_map/town/town_scene.dart';
import 'package:music_player/features/music_map/town/town_signs.dart';
import 'package:music_player/features/music_map/town/town_walk.dart';

import '../../../data/music_map/map_test_kit.dart';

/// A made-up library: songs per kind, in the order of [nineGenres].
const madeUpCounts = [120, 24, 60, 45, 140, 50, 66, 64, 30];

MusicMap mapWith(List<int> counts) {
  var nextId = 1;
  return MusicMap(
    songIdsByKind: {
      for (final (i, count) in counts.indexed)
        if (count > 0) nineGenres[i]: [for (var n = 0; n < count; n++) nextId++],
    },
    notYetSongIds: const [],
    mixSongIds: const [],
  );
}

typedef TownWithSigns = ({TownScene scene, List<TownSign> signs, Size size});

SignStyle signStyle([double textScale = 1]) {
  final styles = AppTextStyles.standard();
  return SignStyle(
    name: styles.mapSignName,
    songs: styles.mapSignSongs,
    numbers: styles.mapSignNumbers,
    small: styles.mapSmallSign,
    scaler: TextScaler.linear(textScale),
  );
}

/// The town of [map] with its signs as the page shows it, where the screen has [room] for it.
TownWithSigns townOf(
  MusicMap map,
  Size room, {
  double textScale = 1,
  List<MapKind> stops = const [],
  String Function(MapKind)? nameOf,
  AppLocalizations? words,
}) {
  final l10n = words ?? AppLocalizationsEn();
  final style = signStyle(textScale);
  final numbers = walkNumbers(stops);
  String name(MapKind kind) => nameOf?.call(kind) ?? mapKindName(l10n, kind);
  final scene = TownScene.of(
    map,
    signs: {
      for (final MapEntry(key: kind, value: songIds) in map.songIdsByKind.entries)
        kind: measureSign(
          name: name(kind),
          songs: songIds.length,
          songsWords: l10n.mapSongs,
          smallWords: l10n.mapSmallSign,
          townWidth: room.width,
          style: style,
        ),
    },
    width: room.width,
    room: room.height,
  );
  final signs = hangSigns(
    scene: scene,
    texts: [
      for (final kind in biggestFirst(map))
        (
          kind: kind,
          name: name(kind),
          songs: l10n.mapSongs(map.songIdsOf(kind).length),
          small: map.songIdsOf(kind).length <= mostSongsOnSmallSign
              ? l10n.mapSmallSign(name(kind), map.songIdsOf(kind).length)
              : null,
        ),
    ],
    style: style,
    numbers: numbers,
  );
  return (scene: scene, signs: signs, size: Size(room.width, scene.height));
}

bool _inside(Offset p, List<Offset> shape) {
  var inside = false;
  for (var i = 0, j = shape.length - 1; i < shape.length; j = i++) {
    final a = shape[i];
    final b = shape[j];
    if ((a.dy > p.dy) != (b.dy > p.dy) &&
        p.dx < (b.dx - a.dx) * (p.dy - a.dy) / (b.dy - a.dy) + a.dx) {
      inside = !inside;
    }
  }
  return inside;
}

/// Whether two outlines overlap.
bool outlinesTouch(List<Offset> a, List<Offset> b) =>
    a.any((p) => _inside(p, b)) || b.any((p) => _inside(p, a));

/// Songs per neighbourhood of a made-up full town.
const fullTown = [
  168, 78, 55, 52, 49, 49, 45, 41, 31, 28, 25, 15, //
  10, 15, 15, 15, 15, 15, 15, 15, 15, 1, 1, 1,
];

/// Every place a town can have.
final everyKind = [
  MapKind.other,
  for (final genre in MapKind.genres) MapKind(genre),
  for (final style in allStyles)
    if (MapKind(style) case final kind when MapKind.ofStyle(style) == kind) kind,
];

/// Full towns: neighbourhoods from everywhere, and all genres with the styles of one, whose homes are
/// close together.
Iterable<MusicMap> fullTowns() sync* {
  final random = Random(16);
  for (var round = 0; round < 100; round++) {
    final mixed = [...everyKind]..shuffle(random);
    final genre = MapKind(round % 4 == 1 ? 'Rock' : 'Electronic');
    final kinds = round.isEven
        ? mixed
        : [
            ...everyKind.where((kind) => !kind.isStyle),
            ...mixed.where((kind) => kind.isStyle && kind.base == genre),
          ];
    final counts = [...fullTown]..shuffle(random);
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

/// The least of a patch that shows over its own sign.
const _leastStrip = 12.0;

List<Offset> _edge(Rect r) => [
  for (var t = 0.0; t < 1; t += 0.05) ...[
    Offset.lerp(r.topLeft, r.topRight, t)!,
    Offset.lerp(r.topRight, r.bottomRight, t)!,
    Offset.lerp(r.bottomRight, r.bottomLeft, t)!,
    Offset.lerp(r.bottomLeft, r.topLeft, t)!,
  ],
];

/// Every broken rule of a town, in words.
List<String> townFaults(TownWithSigns town) {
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
