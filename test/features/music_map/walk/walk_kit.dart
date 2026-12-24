import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/map_walk.dart';
import 'package:music_player/data/music_map/music_map.dart';
import 'package:music_player/features/music_map/map_kind_names.dart';

final walkL10n = AppLocalizationsEn();

/// As many neighbourhoods as a town can have, the longest names among them.
const walkPlaces = [
  MapKind.calmPiano,
  MapKind.stringsAndOrchestra,
  MapKind.filmAndGame,
  MapKind.ambientAndDrifting,
  MapKind.softBallads,
  MapKind.jazzAndAcoustic,
  MapKind.brightPop,
  MapKind.danceBeats,
  MapKind.loudRock,
  MapKind.musicals,
  MapKind.choir,
  MapKind.instrumentalRock,
  MapKind.slowSoulAndRnb,
  MapKind.worldMusic,
  MapKind.bossaNova,
  MapKind.jpop,
  MapKind.kpop,
  MapKind.funkAndDisco,
  MapKind.brazilianMusic,
  MapKind.childrensSongs,
  MapKind.drumAndBass,
  MapKind.hardstyleAndHardcore,
  MapKind.alternativeRock,
  MapKind.rockAndRoll,
];

String walkName(MapKind kind) => mapKindName(walkL10n, kind);

/// [kinds] with 11 songs in the first, 12 in the second, and so on.
MusicMap walkMap(List<MapKind> kinds) {
  var nextId = 1;
  return MusicMap(
    songIdsByKind: {
      for (final (i, kind) in kinds.indexed) kind: [for (var n = 0; n < 11 + i; n++) nextId++],
    },
    notYetSongIds: const [],
    mixSongIds: const [],
  );
}

/// A walk with one song at each of [kinds].
MapWalk walkOver(List<MapKind> kinds) => MapWalk([
  for (final (i, kind) in kinds.indexed) MapWalkStop(kind, [i + 1]),
]);

/// Saves what the app shows as `<name>.png` in the folder WALK_PICTURES; without it, does nothing.
Future<void> saveWalkPicture(WidgetTester tester, String name) async {
  final folder = Platform.environment['WALK_PICTURES'];
  if (folder == null) return;
  final app = tester.renderObject<RenderRepaintBoundary>(
    find.ancestor(of: find.byType(MaterialApp), matching: find.byType(RepaintBoundary)).first,
  );
  await tester.runAsync(() async {
    final image = await app.toImage(pixelRatio: 3);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$folder/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}
