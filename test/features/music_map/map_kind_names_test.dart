import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/features/music_map/map_kind_names.dart';

void main() {
  final l10n = AppLocalizationsEn();

  test('each of the nine neighbourhoods has its own name', () {
    expect(
      {for (final kind in MapKind.values) kind.name: mapKindName(l10n, kind)},
      {
        'calmPiano': 'Calm piano',
        'stringsAndOrchestra': 'Strings and orchestra',
        'filmAndGame': 'Film and game music',
        'ambientAndDrifting': 'Ambient and drifting',
        'softBallads': 'Soft ballads',
        'jazzAndAcoustic': 'Jazz and acoustic',
        'brightPop': 'Bright pop',
        'danceBeats': 'Dance beats',
        'loudRock': 'Loud rock',
      },
    );
  });

  test('"Playing from" for a neighbourhood and for a walk', () {
    expect(l10n.mapKindPlayingFrom(mapKindName(l10n, MapKind.calmPiano)), 'Music map · Calm piano');
    expect(l10n.mapWalkPlayingFrom, 'Your walk on the map');
  });
}
