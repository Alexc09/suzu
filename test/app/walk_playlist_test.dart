import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/walk_playlist.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/map_walk.dart';
import 'package:music_player/features/playlists/playlist_names.dart';

import '../data/music_map/map_test_kit.dart';

final _l10n = AppLocalizationsEn();

String _name(List<String> tags, {int? number}) => walkPlaylistName(
  _l10n,
  MapWalk([
    for (final tag in tags) MapWalkStop(MapKind(tag), const [1]),
  ]),
  number: number,
);

void main() {
  test('says where the walk begins and ends', () {
    expect(_name(['Jazz', 'Pop', 'Rock']), 'Walk from Jazz to Rock');
    expect(_name(['Jazz', 'Pop', 'Jazz']), 'Walk from Jazz and back');
    expect(_name(['Jazz', 'Rock'], number: 2), 'Walk from Jazz to Rock 2');
  });

  test('a name too long for the field loses the genres behind its styles', () {
    const stops = ['Folk, World, & Country---Nordic', 'Electronic---Modern Classical'];
    expect(_name(stops), 'Walk from Nordic to Modern classical');
    expect(_name(stops, number: 12), 'Walk from Nordic to Modern classical 12');
  });

  test('no name is longer than the field, and a number is never cut off', () {
    final kinds = {
      for (final style in allStyles) MapKind.ofStyle(style),
      for (final genre in MapKind.genres) MapKind(genre),
      MapKind.other,
    };
    for (final from in kinds) {
      for (final to in kinds) {
        final name = _name([from.tag, to.tag], number: 100);
        expect(name.characters.length, lessThanOrEqualTo(maxPlaylistNameLength), reason: name);
        expect(name, endsWith(' 100'));
      }
    }
  });
}
