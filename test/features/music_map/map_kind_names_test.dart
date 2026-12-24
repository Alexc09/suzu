import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/features/music_map/map_kind_names.dart';

void main() {
  final l10n = AppLocalizationsEn();

  test('every neighbourhood has its own name, and no two the same', () {
    final names = {for (final kind in MapKind.values) kind.name: mapKindName(l10n, kind)};
    expect(names.values.toSet(), hasLength(MapKind.values.length));
    expect(names, {
      'calmPiano': 'Calm piano',
      'stringsAndOrchestra': 'Strings and orchestra',
      'filmAndGame': 'Film and game music',
      'ambientAndDrifting': 'Ambient and drifting',
      'softBallads': 'Soft ballads',
      'jazzAndAcoustic': 'Jazz and acoustic',
      'brightPop': 'Bright pop',
      'danceBeats': 'Dance beats',
      'loudRock': 'Loud rock',
      'musicals': 'Musicals',
      'baroque': 'Baroque',
      'opera': 'Opera',
      'choir': 'Choir',
      'newAge': 'New age',
      'chillout': 'Chillout',
      'darkAmbient': 'Dark ambient',
      'instrumentalRock': 'Instrumental rock',
      'kpopBallads': 'K-pop ballads',
      'jpopBallads': 'J-pop ballads',
      'rockBallads': 'Rock ballads',
      'slowSoulAndRnb': 'Slow soul and R&B',
      'latinBallads': 'Latin ballads',
      'blues': 'Blues',
      'folk': 'Folk',
      'country': 'Country',
      'worldMusic': 'World music',
      'bossaNova': 'Bossa nova',
      'swing': 'Swing',
      'jazzFusion': 'Jazz fusion',
      'jpop': 'J-pop',
      'kpop': 'K-pop',
      'indiePop': 'Indie pop',
      'bollywood': 'Bollywood',
      'schlager': 'Schlager',
      'soulAndRnb': 'Soul and R&B',
      'funkAndDisco': 'Funk and disco',
      'reggaeton': 'Reggaeton',
      'brazilianMusic': 'Brazilian music',
      'latin': 'Latin',
      'reggae': 'Reggae',
      'childrensSongs': "Children's songs",
      'house': 'House',
      'techno': 'Techno',
      'trance': 'Trance',
      'drumAndBass': 'Drum and bass',
      'dubstepAndGarage': 'Dubstep and garage',
      'hardstyleAndHardcore': 'Hardstyle and hardcore',
      'eurodance': 'Eurodance',
      'disco': 'Disco',
      'synthPop': 'Synth-pop',
      'trap': 'Trap',
      'hipHop': 'Hip hop',
      'heavyMetal': 'Heavy metal',
      'punk': 'Punk',
      'indieRock': 'Indie rock',
      'alternativeRock': 'Alternative rock',
      'classicRock': 'Classic rock',
      'newWave': 'New wave',
      'rockAndRoll': 'Rock and roll',
    });
  });

  test('"Playing from" for a neighbourhood and for a walk', () {
    expect(l10n.mapKindPlayingFrom(mapKindName(l10n, MapKind.calmPiano)), 'Music map · Calm piano');
    expect(l10n.mapWalkPlayingFrom, 'Your walk on the map');
  });
}
