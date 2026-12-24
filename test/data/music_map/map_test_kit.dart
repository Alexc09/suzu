import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/data/labels/style_catalogue_parse.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/logic/song_facts.dart';
import 'package:music_player/data/music_map/map_kind.dart';

/// The map's numbers and styles as the app ships them.
final MusicMapTuning shippedMapTuning = Tuning.parse(
  File(Tuning.assetPath).readAsStringSync(),
).tuning.musicMap;

/// The 400 style labels the AI knows.
final List<String> allStyles = [
  ...(jsonDecode(File(styleCatalogueAssetPath).readAsStringSync())
          as Map<String, Object?>)['styles']!
      as List<Object?>,
].cast<String>();

/// Nine genres for made-up maps.
const nineGenres = [
  MapKind('Classical'),
  MapKind('Blues'),
  MapKind('Stage & Screen'),
  MapKind('Folk, World, & Country'),
  MapKind('Latin'),
  MapKind('Jazz'),
  MapKind('Pop'),
  MapKind('Electronic'),
  MapKind('Rock'),
];

/// One made-up song's facts.
SongFacts mapFacts({
  int songId = 1,
  String? style,
  bool isSung = false,
  double energy = 0.5,
  Set<InstrumentTag> instruments = const {},
  Set<SongMood> moods = const {},
  Set<String>? styles,
  Set<LabelField> fixedFields = const {},
  Set<TagFamily> fixedFamilies = const {},
  bool isMix = false,
}) => SongFacts(
  songId: songId,
  styles: styles ?? {?style},
  hasVocals: isSung,
  languageCode: null,
  moods: moods,
  bpm: null,
  tempo: null,
  energy: energy,
  energyWord: energyWordOf(energy, const SongTagTuning()),
  aiTopStyle: style,
  aiLanguageCode: null,
  aiLanguageProbability: null,
  fixedFields: fixedFields,
  instruments: instruments,
  fixedFamilies: fixedFamilies,
  isMix: isMix,
);

/// Songs with random AI guesses, ids from 1.
List<SongTagGuesses> randomGuesses(int count, Random random) => [
  for (var id = 1; id <= count; id++)
    SongTagGuesses(
      labels: SongLabelGuesses(
        songId: id,
        styles: [for (var i = 0; i < 3; i++) allStyles[random.nextInt(allStyles.length)]],
        styleScores: [0.6, random.nextDouble() * 0.4, random.nextDouble() * 0.2],
        hasVocals: random.nextBool(),
        languageCode: null,
        languageProbability: null,
        scores: MoodInstrumentScores(
          relaxed: random.nextDouble(),
          happy: random.nextDouble(),
          sad: random.nextDouble(),
          aggressive: random.nextDouble(),
          party: random.nextDouble(),
          acoustic: random.nextDouble(),
          instrumentScoresJson: jsonEncode({
            'piano': random.nextDouble(),
            'drums': random.nextDouble(),
            'guitar': random.nextDouble(),
            'strings': random.nextDouble(),
            'flute': random.nextDouble(),
          }),
        ),
      ),
      bpm: null,
      danceability: random.nextDouble(),
      durationMs: 200000,
      title: 'Song $id',
    ),
];
