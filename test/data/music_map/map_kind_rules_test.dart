import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/logic/song_facts.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/map_kind_rules.dart';

import 'map_test_kit.dart';

const _piano = {InstrumentTag.piano};
const _pianoAndDrums = {InstrumentTag.piano, InstrumentTag.drums};
const _aggressive = {SongMood.aggressive};
const _acoustic = {SongMood.acoustic};

/// Smaller than any step a real energy makes near a limit.
const _bit = 0.0001;

void main() {
  final tuning = shippedMapTuning;
  MapKind kindOf(SongFacts facts) => mapKindOf(facts, tuning);

  void row(String name, MapKind kind, List<SongFacts> songs) => test(name, () {
    expect(songs.length, greaterThanOrEqualTo(3));
    for (final (i, song) in songs.indexed) {
      expect(kindOf(song), kind, reason: 'song $i: ${song.aiTopStyle}, energy ${song.energy}');
    }
  });

  group('the table:', () {
    row('Stage & Screen is film and game music', MapKind.filmAndGame, [
      mapFacts(style: 'Stage & Screen---Soundtrack', energy: -0.3, instruments: _piano),
      mapFacts(style: 'Stage & Screen---Score', energy: 0.9, moods: _aggressive),
      mapFacts(style: 'Stage & Screen---Musical', isSung: true, energy: 0.1),
    ]);
    row('Classical with a clear piano is calm piano', MapKind.calmPiano, [
      mapFacts(style: 'Classical---Impressionist', instruments: _piano, pianoScore: 0.5),
      mapFacts(style: 'Classical---Romantic', energy: -0.3, instruments: _piano),
      mapFacts(style: 'Classical---Baroque', energy: 0.9, instruments: _pianoAndDrums),
      mapFacts(style: 'Classical---Modern', isSung: true, instruments: _piano),
    ]);
    row('Classical without a piano is strings and orchestra', MapKind.stringsAndOrchestra, [
      mapFacts(style: 'Classical---Baroque', instruments: {InstrumentTag.violin}),
      mapFacts(style: 'Classical---Opera', isSung: true, energy: -0.2),
      mapFacts(style: 'Classical---Romantic', energy: 0.9, moods: _aggressive),
    ]);
    row(
      'Classical with a piano among others is strings and orchestra',
      MapKind.stringsAndOrchestra,
      [
        mapFacts(style: 'Classical---Romantic', instruments: _piano, pianoScore: 0.5 - _bit),
        mapFacts(style: 'Classical---Romantic', energy: -0.3, instruments: _piano, pianoScore: 0.1),
        mapFacts(style: 'Classical---Modern', isSung: true, instruments: _piano, pianoScore: 0.3),
      ],
    );
    row('instrument tags the user has fixed count as they are', MapKind.calmPiano, [
      for (final score in [0.0, 0.3, 0.49])
        mapFacts(
          style: 'Classical---Romantic',
          instruments: _piano,
          pianoScore: score,
          fixedFamilies: {TagFamily.instrument},
        ),
    ]);
    row('a quiet piano piece of another style is calm piano', MapKind.calmPiano, [
      mapFacts(style: 'Pop---J-pop', energy: -_bit, instruments: _piano),
      mapFacts(style: 'Electronic---Ambient', energy: -0.2, instruments: _piano),
      mapFacts(style: 'Rock---Soft Rock', energy: -_bit, instruments: _piano),
      mapFacts(energy: -0.3, instruments: _piano),
    ]);
    row('a piano piece from the limit up follows its style', MapKind.ambientAndDrifting, [
      mapFacts(style: 'Pop---J-pop', energy: 0, instruments: _piano),
      mapFacts(style: 'Electronic---Ambient', energy: 0, instruments: _piano),
      mapFacts(style: 'Pop---J-pop', energy: _bit, instruments: _piano),
      // Drums: not a piano piece.
      mapFacts(style: 'Pop---J-pop', energy: -0.2, instruments: _pianoAndDrums),
    ]);
    row('quiet sung rock is a soft ballad', MapKind.softBallads, [
      mapFacts(style: 'Rock---Soft Rock', isSung: true, energy: -_bit),
      mapFacts(style: 'Rock---Alternative Rock', isSung: true, energy: -0.3),
      mapFacts(style: 'Rock---Indie Rock', isSung: true, energy: -0.1, instruments: _piano),
    ]);
    row('quiet rock without singing drifts', MapKind.ambientAndDrifting, [
      mapFacts(style: 'Rock---Post Rock', energy: 0.3 - _bit),
      mapFacts(style: 'Rock---Shoegaze', energy: 0),
      mapFacts(style: 'Rock---Post Rock', energy: -0.3),
      mapFacts(style: 'Rock---Shoegaze', energy: -0.1, instruments: _pianoAndDrums),
    ]);
    row('other rock is loud rock', MapKind.loudRock, [
      mapFacts(style: 'Rock---Soft Rock', isSung: true, energy: 0),
      mapFacts(style: 'Rock---Post Rock', energy: 0.3),
      mapFacts(style: 'Rock---Punk', isSung: true, energy: 0.9),
    ]);
    row('an aggressive song above the limit is loud rock', MapKind.loudRock, [
      mapFacts(style: 'Pop---J-pop', isSung: true, energy: 0.6 + _bit, moods: _aggressive),
      mapFacts(style: 'Jazz---Fusion', energy: 0.6 + _bit, moods: _aggressive),
      mapFacts(energy: 0.8, moods: _aggressive),
    ]);
    row('at the limit, or not aggressive, it is not', MapKind.brightPop, [
      mapFacts(style: 'Pop---J-pop', isSung: true, energy: 0.6, moods: _aggressive),
      mapFacts(style: 'Pop---J-pop', isSung: true, energy: 0.6 - _bit, moods: _aggressive),
      mapFacts(style: 'Pop---J-pop', isSung: true, energy: 0.9),
    ]);
    row('the drifting electronic styles, at any energy, sung or not', MapKind.ambientAndDrifting, [
      mapFacts(style: 'Electronic---Ambient', energy: 0.9),
      mapFacts(style: 'Electronic---Dark Ambient', isSung: true, energy: -0.2),
      mapFacts(style: 'Electronic---Downtempo', isSung: true, energy: 0.5),
      mapFacts(style: 'Electronic---New Age', energy: 0.31),
    ]);
    row('quiet electronic music without singing drifts', MapKind.ambientAndDrifting, [
      mapFacts(style: 'Electronic---House', energy: 0.3 - _bit),
      mapFacts(style: 'Electronic---Trance', energy: 0),
      mapFacts(style: 'Electronic---IDM', energy: -0.3),
    ]);
    row('quiet electronic music with singing is a soft ballad', MapKind.softBallads, [
      mapFacts(style: 'Electronic---House', isSung: true, energy: 0.3 - _bit),
      mapFacts(style: 'Electronic---Synth-pop', isSung: true, energy: 0),
      mapFacts(style: 'Electronic---Trip Hop', isSung: true, energy: -0.3),
    ]);
    row('other electronic music and hip hop are dance beats', MapKind.danceBeats, [
      mapFacts(style: 'Electronic---House', energy: 0.3),
      mapFacts(style: 'Electronic---Synth-pop', isSung: true, energy: 0.3 + _bit),
      mapFacts(style: 'Electronic---Hardcore', energy: 0.9, moods: _aggressive),
      mapFacts(style: 'Hip Hop---Boom Bap', isSung: true, energy: -0.3),
      mapFacts(style: 'Hip Hop---Trap', isSung: true, energy: 0.9, moods: _aggressive),
    ]);
    row('jazz, blues, folk and brass are jazz and acoustic', MapKind.jazzAndAcoustic, [
      mapFacts(style: 'Jazz---Cool Jazz', energy: -0.3, instruments: _piano),
      mapFacts(style: 'Blues---Piano Blues', energy: -0.3, instruments: _piano),
      mapFacts(style: 'Folk, World, & Country---Folk', isSung: true, energy: 0.9),
      mapFacts(style: 'Brass & Military---Marches', energy: 0.5),
      mapFacts(style: 'Jazz---Fusion', energy: 0.6, moods: _aggressive),
    ]);
    row('calm sung folk is a soft ballad', MapKind.softBallads, [
      mapFacts(style: 'Folk, World, & Country---Folk', isSung: true, energy: -_bit),
      mapFacts(style: 'Folk, World, & Country---Fado', isSung: true, energy: -0.3),
      mapFacts(style: 'Folk, World, & Country---Country', isSung: true, energy: -0.1),
    ]);
    row('other folk stays jazz and acoustic', MapKind.jazzAndAcoustic, [
      mapFacts(style: 'Folk, World, & Country---Folk', isSung: true, energy: 0),
      mapFacts(style: 'Folk, World, & Country---Celtic', energy: -0.3),
      mapFacts(style: 'Jazz---Vocal', isSung: true, energy: -0.3),
      mapFacts(style: 'Blues---Delta Blues', isSung: true, energy: -0.3),
    ]);
    row('other sung songs: ballads and quiet ones are soft ballads', MapKind.softBallads, [
      mapFacts(style: 'Pop---Ballad', isSung: true, energy: 0.9),
      mapFacts(style: 'Pop---J-pop', isSung: true, energy: 0.35 - _bit),
      mapFacts(style: 'Latin---Bolero', isSung: true, energy: -0.3),
      mapFacts(isSung: true, energy: 0),
    ]);
    row('other quiet acoustic songs without singing', MapKind.jazzAndAcoustic, [
      mapFacts(style: 'Pop---J-pop', energy: 0.35 - _bit, moods: _acoustic),
      mapFacts(style: 'Latin---Flamenco', energy: 0, moods: _acoustic),
      mapFacts(energy: -0.3, moods: _acoustic),
    ]);
    row('other quiet songs without singing drift', MapKind.ambientAndDrifting, [
      mapFacts(style: 'Pop---J-pop', energy: 0.35 - _bit),
      mapFacts(style: 'Pop---Ballad', energy: 0),
      mapFacts(style: 'Non-Music---Field Recording', energy: -0.3),
    ]);
    row('the rest is bright pop', MapKind.brightPop, [
      mapFacts(style: 'Pop---J-pop', isSung: true, energy: 0.35),
      mapFacts(style: 'Funk / Soul---Funk', energy: 0.35 + _bit, moods: _acoustic),
      mapFacts(style: 'Reggae---Ska', isSung: true, energy: 0.9),
      mapFacts(energy: 0.5),
    ]);
  });

  test('every style group of the labels file has the kind its rule names', () {
    final lively = <String, Set<MapKind>>{};
    for (final style in allStyles) {
      (lively[style.split(styleGroupSeparator).first] ??= {}).add(
        kindOf(mapFacts(style: style, isSung: true, energy: 0.5)),
      );
    }
    expect(lively, {
      'Stage & Screen': {MapKind.filmAndGame},
      'Classical': {MapKind.stringsAndOrchestra},
      'Rock': {MapKind.loudRock},
      'Electronic': {MapKind.danceBeats, MapKind.ambientAndDrifting},
      'Hip Hop': {MapKind.danceBeats},
      'Jazz': {MapKind.jazzAndAcoustic},
      'Blues': {MapKind.jazzAndAcoustic},
      'Folk, World, & Country': {MapKind.jazzAndAcoustic},
      'Brass & Military': {MapKind.jazzAndAcoustic},
      'Pop': {MapKind.brightPop, MapKind.softBallads},
      'Funk / Soul': {MapKind.brightPop},
      'Latin': {MapKind.brightPop},
      'Reggae': {MapKind.brightPop},
      "Children's": {MapKind.brightPop},
      'Non-Music': {MapKind.brightPop},
    });
  });

  test('each of the 400 styles gives a kind, sung or not, at 5 energies', () {
    expect(allStyles, hasLength(400));
    final kinds = <MapKind>{};
    for (final style in allStyles) {
      for (final isSung in [true, false]) {
        for (final energy in [songEnergyLowest, -0.1, 0.2, 0.5, songEnergyHighest]) {
          kinds.add(kindOf(mapFacts(style: style, isSung: isSung, energy: energy)));
        }
      }
    }
    // Calm piano needs a Piano tag.
    expect(kinds, MapKind.nine.toSet()..remove(MapKind.calmPiano));
  });

  group('after a style fix', () {
    const fixed = {LabelField.style};

    test('the AI\'s best guess counts while the song still has it', () {
      final song = mapFacts(
        style: 'Rock---Punk',
        styles: {'Classical---Baroque', 'Rock---Punk'},
        fixedFields: fixed,
      );
      expect(mapStyleOf(song), 'Rock---Punk');
    });

    test('else the first style by name', () {
      final song = mapFacts(
        style: 'Rock---Punk',
        styles: {'Pop---J-pop', 'Jazz---Fusion'},
        fixedFields: fixed,
      );
      expect(mapStyleOf(song), 'Jazz---Fusion');
      expect(kindOf(song), MapKind.jazzAndAcoustic);
    });

    test('"don\'t tag" leaves no style, and the song still has a kind', () {
      final song = mapFacts(style: 'Rock---Punk', styles: {}, fixedFields: fixed);
      expect(mapStyleOf(song), isNull);
      expect(kindOf(song), MapKind.brightPop);
    });

    test('without a fix the shown styles do not matter', () {
      expect(mapStyleOf(mapFacts(style: 'Rock---Punk', styles: {})), 'Rock---Punk');
    });
  });

  test('adding, removing or fixing any other song never changes a song\'s kind', () {
    final random = Random(7);
    final guesses = randomGuesses(500, random);
    Map<int, MapKind> kindsOf(
      List<SongTagGuesses> songs, [
      List<UserLabelFix> fixes = const [],
      List<TagFamilyFix> familyFixes = const [],
    ]) {
      final facts = computeLibraryFacts(
        songs,
        fixes,
        labelTuning: const LabelTuning(),
        tagTuning: const SongTagTuning(),
        familyFixes: familyFixes,
      ).factsBySongId;
      return {for (final song in facts.values) song.songId: kindOf(song)};
    }

    final all = kindsOf(guesses);
    expect(all.values.toSet(), MapKind.nine.toSet(), reason: 'the made-up songs use every kind');

    // Alone, and with half of the others: as in the whole library.
    for (final song in guesses.take(100)) {
      expect(kindsOf([song]), {song.songId: all[song.songId]});
    }
    final half = [
      for (final song in guesses)
        if (random.nextBool()) song,
    ];
    expect(kindsOf(half), {for (final song in half) song.songId: all[song.songId]});

    // Fixes of the even songs, and labels hidden in the whole library, leave the odd ones alone.
    final fixes = [
      for (final song in guesses)
        if (song.songId.isEven) ...[
          UserLabelFix(
            songId: song.songId,
            field: LabelField.style,
            action: LabelFixAction.clear,
            value: null,
          ),
          UserLabelFix(
            songId: song.songId,
            field: LabelField.style,
            action: LabelFixAction.set,
            value: allStyles[random.nextInt(allStyles.length)],
          ),
        ],
      for (final style in allStyles)
        UserLabelFix(
          songId: null,
          field: LabelField.style,
          action: LabelFixAction.hide,
          value: style,
        ),
    ];
    final familyFixes = [
      for (final tag in InstrumentTag.values)
        TagFamilyFix(
          songId: null,
          family: TagFamily.instrument,
          action: LabelFixAction.hide,
          value: tag.name,
        ),
      for (final mood in SongMood.values)
        TagFamilyFix(
          songId: null,
          family: TagFamily.mood,
          action: LabelFixAction.hide,
          value: mood.name,
        ),
    ];
    final afterFixes = kindsOf(guesses, fixes, familyFixes);
    final moved = [
      for (final id in all.keys)
        if (afterFixes[id] != all[id]) id,
    ];
    expect(moved, isNotEmpty, reason: 'the fixes do something');
    expect(moved.where((id) => id.isOdd), isEmpty);
  });

  group('musicMap in tuning.json', () {
    test('matches the built-in defaults', () {
      const d = MusicMapTuning();
      expect(
        [
          tuning.calmPianoBelowEnergy,
          tuning.quietRockBelowEnergy,
          tuning.loudAboveEnergy,
          tuning.quietElectronicBelowEnergy,
          tuning.quietBelowEnergy,
          tuning.mostNeighbourhoods,
          tuning.splitFromSongs,
          tuning.splitFromShare,
          tuning.splitAlwaysFromSongs,
          tuning.partFromSongs,
          tuning.partFromShare,
          tuning.partStaysFromSongs,
          tuning.partSwapTimes,
          tuning.splitMostNotYetShare,
          tuning.walkSongs,
          tuning.walkLeastSongsPerStop,
          tuning.walkLineGap,
          tuning.walkLinePoints,
          tuning.bubbleFriction,
          tuning.bubblePush,
          tuning.bubbleBounce,
          tuning.bubbleGap,
        ],
        [
          d.calmPianoBelowEnergy,
          d.quietRockBelowEnergy,
          d.loudAboveEnergy,
          d.quietElectronicBelowEnergy,
          d.quietBelowEnergy,
          d.mostNeighbourhoods,
          d.splitFromSongs,
          d.splitFromShare,
          d.splitAlwaysFromSongs,
          d.partFromSongs,
          d.partFromShare,
          d.partStaysFromSongs,
          d.partSwapTimes,
          d.splitMostNotYetShare,
          d.walkSongs,
          d.walkLeastSongsPerStop,
          d.walkLineGap,
          d.walkLinePoints,
          d.bubbleFriction,
          d.bubblePush,
          d.bubbleBounce,
          d.bubbleGap,
        ],
      );
      expect(tuning.ambientStyles, d.ambientStyles);
      expect(tuning.balladStyles, d.balladStyles);
    });

    test('a part stays with fewer songs than it needs to appear', () {
      expect(tuning.partStaysFromSongs, lessThan(tuning.partFromSongs));
    });

    test('the most neighbourhoods can be every one there is, not more', () {
      int most(int number) => Tuning.parse(
        '{"version": 1, "musicMap": {"mostNeighbourhoods": $number}}',
      ).tuning.musicMap.mostNeighbourhoods;
      expect(most(MapKind.nine.length), MapKind.nine.length);
      expect(most(MapKind.values.length), MapKind.values.length);
      expect(most(MapKind.nine.length - 1), tuning.mostNeighbourhoods);
      expect(most(MapKind.values.length + 1), tuning.mostNeighbourhoods);
    });

    test('names only styles that exist', () {
      expect(allStyles, containsAll([...tuning.ambientStyles, ...tuning.balladStyles]));
      expect(tuning.ambientStyles, everyElement(startsWith('Electronic---')));
    });

    test('a bad value falls back alone and is reported', () {
      final result = Tuning.parse(
        '{"version": 1, "musicMap": {"loudAboveEnergy": 3, "quietBelowEnergy": 0.2}}',
      );
      expect(result.tuning.musicMap.loudAboveEnergy, 0.6);
      expect(result.tuning.musicMap.quietBelowEnergy, 0.2);
      expect(result.problems, contains(startsWith('musicMap.loudAboveEnergy = 3 is not valid')));
    });
  });
}
