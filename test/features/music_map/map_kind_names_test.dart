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

  test('every apostrophe in a name is a curly one', () {
    expect(everyKind.map((kind) => mapKindName(l10n, kind)).where((n) => n.contains("'")), isEmpty);
  });

  test('a genre has a plain name of the map, a style its name in sentence case', () {
    expect(MapKind.genres.map(name), [
      'Blues',
      'Brass and marches',
      'Children’s music',
      'Classical',
      'Electronic',
      'Folk, world and country',
      'Funk and soul',
      'Hip hop',
      'Jazz',
      'Latin',
      'Pop',
      'Reggae',
      'Rock',
      'Film, games and stage',
    ]);
    expect(mapKindName(l10n, MapKind.other), 'Other music');
    expect(name('Pop---J-pop'), 'J-pop');
    expect(name('Rock---Heavy Metal'), 'Heavy metal');
  });

  test('a word that does not say what music it is comes with its genre', () {
    expect(name('Classical---Contemporary'), 'Contemporary classical');
    expect(name('Classical---Modern'), 'Modern classical');
    expect(name('Classical---Romantic'), 'Romantic classical');
    expect(name('Electronic---Modern Classical'), 'Modern classical (Electronic)');
    expect(name('Rock---Hardcore'), 'Hardcore (Rock)');
    expect(name('Electronic---Hardcore'), 'Hardcore (Electronic)');
    expect(name('Electronic---Latin'), 'Latin (Electronic)');
    expect(name('Pop---Vocal'), 'Vocal (Pop)');
    expect(name('Electronic---Dub'), 'Dub (Electronic)');
    expect(name('Rock---Crust'), 'Crust (Rock)');
    expect(name('Funk / Soul---Rhythm & Blues'), 'Rhythm and blues (Funk and soul)');
    expect(name('Funk / Soul---Disco'), 'Disco (Funk and soul)');
  });

  test('what a neighbourhood holds', () {
    String line(MapKind kind, {bool apart = false}) =>
        mapKindLine(l10n, kind, hasStylesApart: apart);
    expect(line(const MapKind('Pop---J-pop')), 'Part of Pop');
    expect(line(const MapKind('Stage & Screen---Score')), 'Part of Film, games and stage');
    expect(line(const MapKind('Rock')), 'All your songs of this kind');
    expect(line(const MapKind('Rock'), apart: true), 'Your other songs of this kind');
    expect(line(MapKind.other), 'Songs and sounds without a style');
  });

  test('every genre has its own icon, and its styles have the same', () {
    final icons = {for (final kind in everyKind) kind.base: mapKindIcon(kind.base)};
    expect(icons.values.toSet(), hasLength(MapKind.genres.length + 1));
    for (final kind in everyKind) {
      expect(mapKindIcon(kind), icons[kind.base], reason: '$kind');
    }
  });

  test('the styles of a genre take the shades 1, 2, 3 by name, then 1 again', () {
    const rock = ['Rock---Acid Rock', 'Rock---Grunge', 'Rock---Indie Rock', 'Rock---Punk'];
    final shades = mapKindShades([
      for (final tag in [...rock.reversed, 'Rock', 'Pop---J-pop']) MapKind(tag),
    ]);
    expect([for (final tag in rock) shades[MapKind(tag)]], [1, 2, 3, 1]);
    expect(shades[const MapKind('Rock')], 0);
    expect(shades[const MapKind('Pop---J-pop')], 1);
  });

  test('"Playing from" for a neighbourhood and for a walk', () {
    expect(l10n.mapKindPlayingFrom(name('Pop---J-pop')), 'Music map · J-pop');
    expect(l10n.mapWalkPlayingFrom, 'Your walk on the map');
  });
}
