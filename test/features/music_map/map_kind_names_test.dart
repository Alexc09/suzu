import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/features/music_map/map_kind_look.dart';
import 'package:music_player/features/music_map/map_kind_names.dart';

import '../../data/music_map/map_test_kit.dart';

void main() {
  final l10n = AppLocalizationsEn();
  final everyKind = {
    MapKind.other,
    for (final genre in MapKind.genres) MapKind(genre),
    for (final style in allStyles) MapKind.ofStyle(style),
  };
  String name(String tag) => mapKindName(l10n, MapKind(tag));

  test('no two of all neighbourhoods have the same name, whatever the capitals', () {
    final byName = <String, List<MapKind>>{};
    for (final kind in everyKind) {
      (byName[mapKindName(l10n, kind).toLowerCase()] ??= []).add(kind);
    }
    expect(byName.values.where((kinds) => kinds.length > 1), isEmpty);
  });

  test('a genre has the name it has in Library > Styles, a style the word of the app', () {
    for (final genre in MapKind.genres) {
      expect(name(genre), genre);
    }
    expect(mapKindName(l10n, MapKind.other), 'Other music');
    expect(name('Pop---J-pop'), 'J-pop');
    expect(name('Rock---Heavy Metal'), 'Heavy Metal');
  });

  test('a word that does not say what music it is comes with its genre', () {
    expect(name('Classical---Contemporary'), 'Contemporary classical');
    expect(name('Classical---Modern'), 'Modern classical');
    expect(name('Classical---Romantic'), 'Romantic classical');
    expect(name('Electronic---Modern Classical'), 'Modern Classical (Electronic)');
    expect(name('Rock---Hardcore'), 'Hardcore (Rock)');
    expect(name('Electronic---Hardcore'), 'Hardcore (Electronic)');
    expect(name('Electronic---Latin'), 'Latin (Electronic)');
    expect(name('Pop---Vocal'), 'Vocal (Pop)');
    expect(name('Reggae---Reggae'), 'Reggae (style)');
  });

  test('what a neighbourhood holds', () {
    String line(MapKind kind, {bool apart = false}) =>
        mapKindLine(l10n, kind, hasStylesApart: apart);
    expect(line(const MapKind('Pop---J-pop')), 'Songs with the style J-pop');
    expect(line(const MapKind('Classical---Modern')), 'Songs with the style Modern');
    expect(line(const MapKind('Rock')), 'All your Rock songs');
    expect(line(const MapKind('Rock'), apart: true), 'Your other Rock songs');
    expect(line(MapKind.other), 'Songs without a style');
  });

  test('every genre has its own icon, and its styles have the same', () {
    final icons = {for (final kind in everyKind) kind.base: mapKindIcon(kind.base)};
    expect(icons.values.toSet(), hasLength(MapKind.genres.length + 1));
    for (final kind in everyKind) {
      expect(mapKindIcon(kind), icons[kind.base], reason: '$kind');
    }
  });

  test('"Playing from" for a neighbourhood and for a walk', () {
    expect(l10n.mapKindPlayingFrom(name('Pop---J-pop')), 'Music map · J-pop');
    expect(l10n.mapWalkPlayingFrom, 'Your walk on the map');
  });
}
