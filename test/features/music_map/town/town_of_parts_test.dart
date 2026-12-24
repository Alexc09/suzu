import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/core/theme/app_typography.dart';
import 'package:music_player/core/theme/map_colors.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/music_map.dart';
import 'package:music_player/features/music_map/layout/town_tuning.dart';
import 'package:music_player/features/music_map/map_kind_names.dart';
import 'package:music_player/features/music_map/town/town_height.dart';
import 'package:music_player/features/music_map/town/town_painter.dart';
import 'package:music_player/features/music_map/town/town_scene.dart';
import 'package:music_player/features/music_map/town/town_signs.dart';

import '../../../data/music_map/map_test_kit.dart';
import '../../../core/ui_test_kit.dart';
import 'town_test_kit.dart';

/// Songs per neighbourhood of a made-up full town.
const _fullTown = [
  168, 78, 55, 52, 49, 49, 45, 41, 31, 28, 25, 15, //
  10, 15, 15, 15, 15, 15, 15, 15, 15, 1, 1, 1,
];

/// Every place a town can have.
final _everyKind = [
  MapKind.other,
  for (final genre in MapKind.genres) MapKind(genre),
  for (final style in allStyles)
    if (MapKind.ofStyle(style) != MapKind.other) MapKind(style),
];

/// Full towns: neighbourhoods from everywhere, and all genres with the styles of one, whose homes are
/// close together.
Iterable<MusicMap> _fullTowns() sync* {
  final random = Random(16);
  for (var round = 0; round < 100; round++) {
    final mixed = [..._everyKind]..shuffle(random);
    final genre = MapKind(round % 4 == 1 ? 'Rock' : 'Electronic');
    final kinds = round.isEven
        ? mixed
        : [
            ..._everyKind.where((kind) => !kind.isStyle),
            ...mixed.where((kind) => kind.isStyle && kind.base == genre),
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

  test('every place has a home of its own; a style is nearest to its own genre', () {
    Offset at(MapKind kind) => Offset(homeOf(kind).x, homeOf(kind).y);
    expect(_everyKind.map(homeOf).toSet(), hasLength(_everyKind.length));
    final genres = _everyKind.where((kind) => !kind.isStyle);
    for (final kind in _everyKind) {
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
      for (final place in TownScene.of(map, const Size(411, 520)).layout.places)
        (place.kind, place.centre, place.radius),
    ];
    expect(places(turned), places(map));
  });

  test('a part gets a place beside the others, and a tap finds it', () {
    final scene = TownScene.of(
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
    );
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

  test('the signs of a full town keep apart and inside, also at the top', () {
    final styles = AppTextStyles.standard();
    for (final box in const [Size(320, 800), Size(360, 720)]) {
      for (final map in _fullTowns()) {
        final scene = TownScene.of(map, box);
        final signs = layoutTownSigns(
          scene: scene,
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
          final houses = scene.neighbourhoods.firstWhere((n) => n.kind == sign.kind).houses;
          if (houses.length <= 2) {
            expect(houses.any((house) => house.box.overlaps(sign.board)), isFalse, reason: reason);
          }
        }
      }
    }
  });

  test('at its least height a town has room for all signs with their counts', () {
    final styles = AppTextStyles.standard();
    for (final places in const [5, 12, 16, 19, 24]) {
      for (final (width, scale) in const [(320.0, 1.0), (360.0, 1.0), (411.0, 1.0), (360.0, 1.3)]) {
        final box = Size(
          width,
          leastTownHeight(places: places, width: width, growth: signGrowth(scale)),
        );
        var crowded = 0;
        for (final full in _fullTowns()) {
          final map = MusicMap(
            songIdsByKind: Map.fromEntries(full.songIdsByKind.entries.take(places)),
            notYetSongIds: const [],
            mixSongIds: const [],
          );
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
            textScaler: TextScaler.linear(scale),
          );
          if (signs.any((sign) => !sign.showsSongs)) crowded++;
        }
        expect(crowded, lessThanOrEqualTo(1), reason: '$places places in $box');
      }
    }
  });

  test('in a town that is too low for all signs, none leaves it', () {
    const box = Size(360, 280);
    final styles = AppTextStyles.standard();
    for (final map in _fullTowns()) {
      final signs = layoutTownSigns(
        scene: TownScene.of(map, box),
        texts: [
          for (final kind in biggestFirst(map))
            (kind: kind, name: mapKindName(AppLocalizationsEn(), kind), songs: '15 songs'),
        ],
        width: box.width,
        height: box.height,
        nameStyle: styles.mapSignName,
        songsStyle: styles.mapSignSongs,
        textScaler: TextScaler.noScaling,
      );
      for (final sign in signs) {
        expect((Offset.zero & box).expandToInclude(sign.board), Offset.zero & box);
      }
    }
  });

  test('a name on two lines makes its sign only as wide as the longer line', () {
    final styles = AppTextStyles.standard();
    const box = Size(360, 400);
    const kind = MapKind('Folk, World, & Country');
    double widthOf(String name) => layoutTownSigns(
      scene: TownScene.of(
        MusicMap(
          songIdsByKind: {
            kind: const [1, 2, 3],
          },
          notYetSongIds: const [],
          mixSongIds: const [],
        ),
        box,
      ),
      texts: [(kind: kind, name: name, songs: '9 songs')],
      width: box.width,
      height: box.height,
      nameStyle: styles.mapSignName,
      songsStyle: styles.mapSignSongs,
      textScaler: TextScaler.noScaling,
    ).single.board.width;
    expect(widthOf('Folk, world and country'), widthOf('Folk, world and'));
  });

  test('the words on a sign are at least 12 px', () {
    final styles = AppTextStyles.standard();
    expect(styles.mapSignName.fontSize, greaterThanOrEqualTo(12));
    expect(styles.mapSignSongs.fontSize, greaterThanOrEqualTo(12));
  });

  test('a part and its sign are painted in the colours of its kind', () {
    final colors = MapColors.from(ColorScheme.fromSeed(seedColor: Colors.teal));
    const box = Size(411, 520);
    for (final part in [
      MapKind('Latin---Salsa'),
      MapKind('Rock---Heavy Metal'),
      MapKind('Rock---Rock & Roll'),
    ]) {
      final own = colors.ofGenre(part.genre, shade: 1);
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
