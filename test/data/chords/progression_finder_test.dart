import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/chords/known_progressions.dart';
import 'package:music_player/data/chords/own_progression.dart' show isSameLoop;
import 'package:music_player/data/chords/progression_finder.dart';
import 'package:music_player/data/chords/progression_key.dart' show fitsKey;
import 'package:music_player/data/config/tuning.dart';

import 'library_progressions_kit.dart';
import 'own_progressions_kit.dart';
import 'progression_test_kit.dart';

List<FoundProgression> _find(String chords, {int? key = 0, bool isMinor = false}) =>
    findIn(timelineOf(chords, key: key, isMinor: isMinor));

List<(String, String?)> _names(List<FoundProgression> found) => [
  for (final progression in found) (progression.numbers, progression.name),
];

void main() {
  test('every known progression is found by its name', () {
    for (final (chords, numbers, name) in [
      ('C G Am F', '1-5-6-4', 'axis'),
      ('Am F C G', '1-5-6-4', 'axis'),
      ('F C G Am', '1-5-6-4', 'axis'),
      ('G Am F C', '1-5-6-4', 'axis'),
      ('C Am F G', '1-6-4-5', 'fifties'),
      ('F G C Am', '1-6-4-5', 'fifties'),
      ('Am F G C', '6-4-5-1', 'komuro'),
      ('C Am Dm G', '1-6-2-5', 'turnaround'),
      ('C A7 D7 G7', '1-6-2-5', 'turnaround'),
      ('Dm G C Am', '1-6-2-5', 'turnaround'),
      ('Am Dm G C', '6-2-5-1', 'circleOfFifths'),
      ('Am7 Dm7 G7 CM7 FM7 Bm7-5 E7', '1-4-7-3-6-2-5', 'circleOfFifths'),
      ('Dm7 G7 CM7', '2-5-1', 'twoFiveOne'),
      ('C F G', '1-4-5', 'threeChords'),
      ('FM7 G7 Em7 Am', '4-5-3-6', 'royalRoad'),
      ('FM7 G7 E7 Am', '4-5-3-6', 'royalRoad'),
      ('F G Em Am Dm G C', '4-5-3-6-2-5-1', 'royalRoad'),
      ('FM7 E7 Am7 C7', '4-3-6-1', 'justTheTwoOfUs'),
      ('FM7 E7 Am7 Gm7:2 C7:2', '4-3-6-5-1', 'justTheTwoOfUs'),
      ('Am G F E', '6-5-4-3', 'andalusian'),
      ('C G Am Em F C F G', '1-5-6-3-4-1-4-5', 'canon'),
      ('C B♭ F', '1-♭7-4', 'mixolydian'),
      ('C7:16 F7:8 C7:8 G7 F7 C7:8', '1-4-1-5-4', 'twelveBarBlues'),
      ('C7:16 F7:8 C7:8 G7 F7 C7 G7', '1-4-1-5-4-1-5', 'twelveBarBlues'),
      ('C7 F7 C7:8 F7:8 C7:8 G7 F7 C7:8', '1-4-1-4-1-5-4', 'twelveBarBlues'),
      ('F G Am C', '4-5-6-1', 'hopscotch'),
      ('A♭ B♭ C', '♭6-♭7-1', 'marioCadence'),
      ('F G A', '4-5-6', 'marioCadence'),
      ('C G Am Em F C Dm G', '1-5-6-3-4-1-2-5', 'junjo'),
      ('Em7 A7 Dm7 G7', '3-6-2-5', 'turnaround'),
      ('E7 A7 D7 G7', '3-6-2-5', 'ragtime'),
      ('Fm7 B♭7 CM7', '4-♭7-1', 'backdoor'),
      ('CM7:2 E♭7:2 A♭M7:2 D♭7:2', '1-♭3-♭6-♭2', 'dameronTurnaround'),
      ('CM7:2 E♭7:2 A♭M7:2 B7:2 EM7:2 G7:2', '1-♭3-♭6-7-3-5', 'coltraneChanges'),
      ('Bm7-5 E7 Am7', '7-3-6', 'minorTwoFiveOne'),
      ('Am G F G', '6-5-4-5', 'aeolianShuttle'),
      ('Am G F Em', '6-5-4-3', 'lament'),
      ('A♭ E♭ B♭ F C', '♭6-♭3-♭7-4-1', 'extendedPlagal'),
      ('F C G D A', '4-1-5-2-6', 'extendedPlagal'),
      ('Am7:16 Dm7:8 Am7:8 F7 E7 Am7:8', '6-2-6-4-3', 'minorBlues'),
      ('Am7:16 Dm7:8 Am7:8 F7 E7 Am7 E7', '6-2-6-4-3-6-3', 'minorBlues'),
      ('Am7:16 Dm7:8 Am7:8 Em7 Dm7 Am7:8', '6-2-6-3-2', 'minorBlues'),
      ('C7 G7 F7:8 C7 G7 C7 G7', '1-5-4-1-5-1-5', 'eightBarBlues'),
      ('C G7 F7:8 C G7:2 F7:2 C G7', '1-5-4-1-5-4-1-5', 'eightBarBlues'),
      ('C7:32 F7:8 C7:8 G7 F7 C7:8', '1-4-1-5-4', 'sixteenBarBlues'),
      ('C7:16 F7:8 C7:8 F7:8 C7:8 G7 F7 C7:8', '1-4-1-4-1-5-4', 'sixteenBarBlues'),
      ('FM7 Em7 Am7 Dm7', '4-3-6-2', 'cityPopDescent'),
      ('FM7 Em7 Am7 Dm7 G7', '4-3-6-2-5', 'cityPopDescent'),
      ('F Em Dm C', '4-3-2-1', 'stepwiseDescent'),
      ('F Fm C', '4-4-1', 'plagalSigh'),
      ('C E F Fm', '1-3-4-4', 'creep'),
      ('D F C', '2-4-1', 'lydianCadence'),
      ('C G B♭ F', '1-5-♭7-4', 'chromaticDescent'),
      ('Am C D F', '6-1-2-4', 'risingSun'),
      ('Am E Am G C G Am E', '6-3-6-5-1-5-6-3', 'folia'),
      ('C G Am E', '1-5-6-3', 'romanesca'),
      ('Am G Am E C G Am E', '6-5-6-3-1-5-6-3', 'passamezzoAntico'),
      ('B♭ E Am', '♭7-3-6', 'neapolitanCadence'),
      ('Dm7 D♭7 CM7', '2-♭2-1', 'tritoneTwoFiveOne'),
      ('CM7 E♭7 D7 D♭7', '1-♭3-2-♭2', 'tritoneTurnaround'),
      ('CM7 E♭7 Dm7 D♭7', '1-♭3-2-♭2', 'tritoneTurnaround'),
      ('CM7 D7 Dm7 G7', '1-2-2-5', 'aTrain'),
      ('Am7 FM7 Bm7-5 E7', '6-4-7-3', 'minorTurnaround'),
      ('Em7 E♭7 Dm7 D♭7', '3-♭3-2-♭2', 'tritoneTurnaround'),
    ]) {
      final found = _find(times(8, chords));
      expect(_names(found), [(numbers, name)], reason: chords);
      expect(found.single.share, greaterThan(0.9), reason: chords);
    }
  });

  test('a minor key is counted from its relative major', () {
    final asMajor = _find(times(8, 'Am F C G'));
    final asMinor = _find(times(8, 'Am F C G'), key: 9, isMinor: true);
    expect(_names(asMinor), _names(asMajor));
  });

  test('every entry of the file is found by its own name, in C major and in A minor', () {
    for (final known in realKnownProgressions) {
      final song = times(8, songOf(known));
      for (final (key, isMinor) in [(0, false), (9, true)]) {
        expect(
          _find(song, key: key, isMinor: isMinor).map((found) => found.name),
          [known.name],
          reason: '$song, ${isMinor ? 'A minor' : 'C major'}',
        );
      }
    }
  });

  test('chains of fifths and close relatives keep their names', () {
    for (final (chords, name) in [
      ('E7 A7 D7 G7 C', 'circleOfFifths'),
      ('Em7 Am7 Dm7 G7 CM7', 'circleOfFifths'),
      ('Bm7-5 E7 Am7 Dm7 G7 CM7', 'circleOfFifths'),
      ('F E7 Am C', 'justTheTwoOfUs'),
      ('Am G F E7', 'andalusian'),
      ('B♭ F C', 'mixolydian'),
    ]) {
      expect(_find(times(8, chords)).map((found) => found.name), [name], reason: chords);
    }
  });

  test('a chorus that sometimes leaves out one chord of its loop keeps its name', () {
    for (final (chords, name) in [
      ('F G C Am F G Am', 'fifties'),
      ('F G Em Am F G Am', 'royalRoad'),
      ('Am F C G Am F G', 'axis'),
    ]) {
      expect(_find(times(6, chords)).map((found) => found.name), [name], reason: chords);
    }
  });

  test('major and minor are not the same step', () {
    expect(_names(_find(times(8, 'Dm G C'))), [('2-5-1', 'twoFiveOne')]);
    expect(_find(times(8, 'D G Cm')), isEmpty);
  });

  test('the same chord again, passing chords and sus chords do not break the loop', () {
    expect(_names(_find(times(8, 'C:2 CM7:2 Am:3.5 E♭:0.5 Dm Gsus4:2 G7:2'))), [
      ('1-6-2-5', 'turnaround'),
    ]);
  });

  test('a part without a chord cuts the row; a short hole does not', () {
    expect(_find('C Am - Dm G - C Am - Dm G - C Am - Dm G'), isEmpty);
    expect(_names(_find(times(8, 'C Am:3.5 -:0.5 Dm G'))), [('1-6-2-5', 'turnaround')]);
  });

  test('one wrong, missing or extra chord in a round does not end it', () {
    for (final odd in ['C Am Em G', 'C Dm G', 'C Am B♭ Dm G']) {
      final found = _find('${times(4, 'C Am Dm G')} $odd ${times(4, 'C Am Dm G')}');
      expect(_names(found), [('1-6-2-5', 'turnaround')], reason: odd);
      expect(found.single.share, greaterThan(0.9), reason: odd);
    }
  });

  test('8 steps that are 4 steps twice, and a changed ending, are the loop of 4', () {
    expect(_names(_find(times(4, 'C G Am F C G Am F'))), [('1-5-6-4', 'axis')]);
    expect(_names(_find(times(5, 'C G Am F C G Am Dm'))), [('1-5-6-4', 'axis')]);
  });

  test('a loop is written as in the list, and plays from where the song starts it', () {
    final found = _find('E♭ B♭ ${times(8, 'Am F C G')}').single;
    expect((found.numbers, found.name), ('1-5-6-4', 'axis'));
    // From the first Am, not from the C that its numbers begin with.
    expect(found.stretches, [(start: testBeat * 8, end: testBeat * (8 + 8 * 16))]);
    expect(_names(_find('E♭ F C G ${times(8, 'Am F C G')}')), [('1-5-6-4', 'axis')]);
  });

  test('a chord that fits the end of the loop before it is still no part of it', () {
    // The G ends the part before; the loop begins on the Am after the wrong chord.
    final found = _find('${times(4, 'F G Em Am')} F E♭ ${times(6, 'Am F C G')}');
    final axis = found.singleWhere((progression) => progression.name == 'axis');
    expect(axis.numbers, '1-5-6-4');
    expect(axis.stretches.single.start, testBeat * (4 * 16 + 8));
  });

  test('a phrase is written as in the list, and each round plays from its own first chord', () {
    final found = _find(times(4, 'Em Dm Am F C G Dm Em F')).single;
    expect((found.numbers, found.name, found.isPhrase), ('1-5-6-4', 'axis', true));
    expect(found.stretches.first, (start: testBeat * 8, end: testBeat * 24));
  });

  test('without a sure name the numbers are still in the list', () {
    final written = {for (final known in realKnownProgressions) known.numbers};
    final found = _find('${times(4, 'F Dm Em C')} ${times(6, 'Am F G C')}').first;
    expect((found.name, found.isWellKnown), (null, true));
    expect(written, contains(found.numbers));
  });

  test('two starts that are as likely, with other names: the numbers only', () {
    // The C before the loop can be the last chord of the part before, or the loop's first one.
    final verse = times(4, 'F Dm Em C');
    final found = _find('$verse ${times(6, 'Am F G C')}').first;
    expect(found.name, isNull);
    expect(found.numbers, anyOf('6-4-5-1', '1-6-4-5'));
    // Both starts have the same name.
    expect(_find('$verse ${times(6, 'G Am F C')}').first.name, 'axis');
  });

  test('12-bar blues needs its own lengths', () {
    expect(_names(_find(times(8, 'C F C G F'))), [('1-4-1-5-4', null)]);
  });

  test('a loop without a name shows its numbers, but only inside the key', () {
    expect(_names(_find(times(8, 'C Em Dm F'))), [('1-3-2-4', null)]);
    expect(_find(times(8, 'C D♭ E♭ F')), isEmpty);
  });

  test('a common loop without a usual name has its id, from whichever step the song starts', () {
    for (final chords in ['C F Am G', 'Am G C F', 'G C F Am']) {
      final found = _find(times(8, chords));
      expect(_names(found), [('1-4-6-5', 'loop-1-4-6m-5')], reason: chords);
      expect(found.single.stretches.single.start, Duration.zero, reason: chords);
    }
    expect(_names(_find(times(8, 'C E Am F'))), [('1-3-6-4', 'loop-1-3-6m-4')]);
    expect(_names(_find(times(8, 'C Em Am F'))), [('1-3-6-4', 'loop-1-3m-6m-4')]);
    // With a chord outside the key, too.
    for (final chords in ['C E♭ F', 'E♭ F C']) {
      expect(_names(_find(times(8, chords))), [('1-♭3-4', 'loop-1-b3-4')], reason: chords);
    }
  });

  test('the loops without a usual name change nothing else in any song', () {
    final named = realKnownProgressions.where((known) => known.hasUsualName).toList();
    final idsWithoutName = {
      for (final known in realKnownProgressions)
        if (!known.hasUsualName) known.name,
    };
    final random = Random(1);
    var newIds = 0;
    var usualNames = 0;
    for (var song = 0; song < 600; song++) {
      final text = madeUpSong(random, realKnownProgressions);
      final timeline = timelineOf(text);
      final before = findProgressions(
        timeline,
        known: named,
        tuning: const ChordProgressionTuning(),
      );
      final after = findIn(timeline);
      // A listed loop with a chord outside the key showed nothing at all before.
      bool isOutsideKey(FoundProgression found) =>
          idsWithoutName.contains(found.name) &&
          !found.steps.every((step) => fitsKey(step.semitones, step.isMinor));
      if (after.any(isOutsideKey)) {
        expect(
          after.map((found) => found.name),
          containsAll([
            for (final old in before)
              if (old.name != null) old.name,
          ]),
          reason: text,
        );
        newIds++;
        continue;
      }
      expect(after, hasLength(before.length), reason: text);
      for (final (index, old) in before.indexed) {
        final now = after[index];
        final isSame = isSameLoop(now.steps, old.steps);
        expect(isSame, isTrue, reason: text);
        // Written from another step, it can leave the last chords of the loop before it out.
        expect(now.stretches.map((s) => s.end), old.stretches.map((s) => s.end), reason: text);
        if (old.name != null) usualNames++;
        if (now.name == old.name) {
          expect(now.steps, old.steps, reason: text);
          expect(now.stretches, old.stretches, reason: text);
          continue;
        }
        expect(old.name, isNull, reason: text);
        expect(idsWithoutName, contains(now.name), reason: text);
        newIds++;
      }
    }
    expect(usualNames, greaterThan(100));
    expect(newIds, greaterThan(30));
  });

  test('nothing when no loop covers enough, when it goes round once, or without a key', () {
    const other = 'C Dm F Em G Dm Am Em F Am G F Dm C Em Dm G Am C F';
    expect(_find('$other ${times(2, 'C G Am F')}'), isEmpty);
    expect(_find(other), isEmpty);
    expect(_find('C G Am F'), isEmpty);
    expect(_find(times(8, 'C G Am F'), key: null), isEmpty);
  });

  test('a second progression only when it covers a good part, and never a third', () {
    final verse = times(5, 'C Am Dm G');
    expect(_names(_find('$verse ${times(3, 'F G Em Am')}')), [
      ('1-6-2-5', 'turnaround'),
      ('4-5-3-6', 'royalRoad'),
    ]);
    expect(_names(_find('$verse $verse ${times(2, 'F G Em Am')}')), [('1-6-2-5', 'turnaround')]);
    expect(
      _find('$verse ${times(3, 'F G Em Am')} ${times(3, 'Am G F E')}').length,
      lessThanOrEqualTo(2),
    );
  });

  group('two that share the song', () {
    const other = 'F Dm Em F C Em G Dm';

    test('a verse and a chorus of 40% each both show', () {
      final verse = times(2, 'C Am Dm G');
      final chorus = times(2, 'F G Em Am');
      final found = _find('$verse $chorus $verse $chorus $other');
      expect(_names(found).toSet(), {('1-6-2-5', 'turnaround'), ('4-5-3-6', 'royalRoad')});
      for (final progression in found) {
        expect(progression.share, closeTo(0.4, 0.03));
      }
    });

    test('not when they cover too little together, and not one of them alone', () {
      final verse = times(3, 'C Am Dm G');
      final chorus = times(3, 'F G Em Am');
      expect(_find('$verse $other $chorus $other'), isEmpty);
      expect(_find('$verse $other Em Am F Em C Dm G'), isEmpty);
    });

    test('the one that covers more is first', () {
      final found = _find('${times(3, 'C Am Dm G')} ${times(4, 'F G Em Am')}');
      expect(_names(found), [('4-5-3-6', 'royalRoad'), ('1-6-2-5', 'turnaround')]);
    });
  });

  group('chords that repeat but do not all fit the key', () {
    test('are told apart from chords that do not repeat', () {
      for (final (chords, key) in [('Am G D', 2), ('Bm A E', 4)]) {
        final song = times(8, chords);
        expect(_find(song, key: key), isEmpty);
        expect(isOutsideKey(timelineOf(song, key: key)), isTrue, reason: chords);
      }
      const noLoop = 'C Dm E♭ F G Am B♭ C D Em F Gm A♭ B♭ C Dm';
      expect(_find(noLoop), isEmpty);
      expect(isOutsideKey(timelineOf(noLoop)), isFalse);
    });

    test('must cover as much of the song as any other', () {
      const other = 'C F Dm E♭ Gm A♭ C Dm F E♭ Am B♭ G C';
      expect(isOutsideKey(timelineOf('${times(2, 'Am G D')} $other', key: 2)), isFalse);
    });

    test('say nothing when a progression shows, or without a key', () {
      expect(isOutsideKey(timelineOf(times(8, 'C G Am F'))), isFalse);
      expect(isOutsideKey(timelineOf(times(8, 'Am D G'), key: null)), isFalse);
    });
  });

  test('each progression says where it plays', () {
    final found = _find(
      '${times(3, 'C Am Dm G')} ${times(2, 'F G Em Am')} ${times(3, 'C Am Dm G')}',
    );
    SongStretch beats(int from, int to) => (start: testBeat * from, end: testBeat * to);
    expect(found.first.stretches, [beats(0, 48), beats(80, 128)]);
    expect(found.last.stretches, [beats(48, 80)]);
  });

  group('a chain', () {
    SongStretch beats(num from, num to) => (start: testBeat * from, end: testBeat * to);
    const fromTwo = 'Dm G C F Bdim Em Am';

    test('is written as in the list, and plays from where it is heard', () {
      for (final song in [times(6, fromTwo), 'Am:1.4 ${times(6, fromTwo)}']) {
        expect(_names(_find(song)), [('1-4-7-3-6-2-5', 'circleOfFifths')], reason: song);
      }
      expect(_find(times(6, fromTwo)).single.stretches, [beats(0, 168)]);
    });

    test('each stretch starts where it is heard, also with a wrong chord in its first round', () {
      final found = _find('${times(3, fromTwo)} E♭m D♭ A♭m Em Am E♭ ${times(3, fromTwo)}');
      expect(found.single.numbers, '1-4-7-3-6-2-5');
      expect(found.single.stretches, [beats(0, 84), beats(96, 192)]);
    });
  });

  test('doubled, held and now and then wrong chords leave a loop its name', () {
    for (final chords in [
      times(8, 'Dm Dm G G C C'),
      times(8, 'Dm G Dm G C'),
      times(8, 'Dm G C:16'),
      times(4, '${times(3, 'Dm G C')} Dm G B♭ C'),
    ]) {
      expect(_names(_find(chords)), [('2-5-1', 'twoFiveOne')], reason: chords);
    }
  });

  test('a 2-5-1 with a tritone substitution is a phrase too', () {
    final found = _find(times(4, 'Dm7 D♭7 CM7 Am F Dm7 D♭7 CM7 Em Am'));
    expect(_names(found), [('2-♭2-1', 'tritoneTwoFiveOne')]);
    expect(found.single.isPhrase, isTrue);
  });

  group('a phrase that comes back with other chords in between', () {
    SongStretch beats(int from, int to) => (start: testBeat * from, end: testBeat * to);
    // Without 3-6 before the 2, which would be a stretch of the circle of fifths.
    const between = 'Am C Em F C F';
    const phrase = 'Dm G C';

    test('shows, with each whole round as its own place', () {
      final found = _find(times(4, '$between $phrase')).single;
      expect((found.numbers, found.name, found.isPhrase), ('2-5-1', 'twoFiveOne', true));
      expect(found.share, closeTo(1 / 3, 1e-9));
      expect(found.stretches, [for (var i = 0; i < 4; i++) beats(36 * i + 24, 36 * i + 36)]);
    });

    test('two rounds in a row are two places, also over a short hole', () {
      final found = _find('${times(3, '$between $phrase')} -:0.5 $phrase $between').single;
      expect(found.isPhrase, isTrue);
      expect(found.stretches, hasLength(4));
      expect(found.stretches[2].end, found.stretches[3].start);
    });

    test('not with 3 rounds, and not when they cover less than 20%', () {
      expect(_find(times(3, '$between $phrase')), isEmpty);
      String song(int restBeats) => times(4, 'Am:$restBeats C Em:8 F C:8 F:8 $phrase');
      expect(_find(song(16)).single.share, 0.2);
      expect(_find(song(17)), isEmpty);
    });

    test('of 4 chords, shows from 10% on, but not with 3 rounds', () {
      String song(int rounds, int restBeats) =>
          times(rounds, 'C Em C:8 Am Em:$restBeats F G Em Am');
      final found = _find(song(4, 124)).single;
      expect((found.numbers, found.name, found.isPhrase), ('4-5-3-6', 'royalRoad', true));
      expect(found.share, 0.1);
      expect(_find(song(4, 125)), isEmpty);
      expect(_find(song(3, 60)), isEmpty);
    });

    test('a longer one wins when it has more than half of the places of its part', () {
      String song(int short) =>
          '${times(4, 'Em C F C Em F Am $phrase')} ${times(short, 'Em C F C Em F $phrase')}';
      final longer = _find(song(3)).single;
      expect((longer.numbers, longer.name), ('6-2-5-1', 'circleOfFifths'));
      expect(longer.stretches, hasLength(4));
      final part = _find(song(4)).single;
      expect((part.numbers, part.stretches.length), ('2-5-1', 8));
    });

    test('a round with a wrong chord does not count', () {
      expect(_find('${times(3, '$between $phrase')} $between Dm E♭ G C'), isEmpty);
    });

    test('three common chords are none', () {
      expect(_find(times(6, 'Am C F G Em C Em F Am G')), isEmpty);
    });

    test('only when nothing else shows, one of the user included', () {
      expect(_find('${times(8, 'C G Am F')} ${times(4, '$between $phrase')}').map((f) => f.name), [
        'axis',
      ]);
      // Outside the key, so only the user's own rule finds this loop; 2-5-1 is a part of it.
      final song = timelineOf(times(8, '$phrase B♭m'));
      expect(findIn(song).single.name, 'twoFiveOne');
      final withOwn = findProgressions(
        song,
        known: [
          ...realKnownProgressions,
          const KnownProgression(
            name: 'own-1',
            group: null,
            steps: [
              (semitones: 2, isMinor: true),
              (semitones: 7, isMinor: false),
              (semitones: 0, isMinor: false),
              (semitones: 10, isMinor: true),
            ],
            hasUsualName: false,
            ownName: 'Mine',
          ),
        ],
        tuning: const ChordProgressionTuning(),
      );
      expect(withOwn.map((found) => found.name), ['own-1']);
    });
  });

  group('a loop of the song\'s own with a whole progression as its heart', () {
    test('has its name, and each whole round is a place', () {
      final found = _find(times(8, 'F C Dm G C')).single;
      expect((found.numbers, found.name), ('2-5-1', 'twoFiveOne'));
      expect(found.isPhrase, isTrue);
      expect(found.stretches, [
        for (var round = 0; round < 8; round++)
          (start: testBeat * (20 * round + 8), end: testBeat * (20 * round + 20)),
      ]);
      expect(found.share, closeTo(0.6, 0.001));
    });

    test('also where the heart goes over the end of the loop', () {
      expect(_names(_find(times(8, 'G C F Dm'))), [('2-5-1', 'twoFiveOne')]);
      expect(_names(_find(times(8, 'Dm G Em C Am'))), [('1-6-2-5', 'turnaround')]);
    });

    test('keeps its numbers with a heart that loops have by chance', () {
      for (final loop in [
        'C G Am F Em', // 1-5-6-4: the four chords of most loops
        'C F G Dm', // 1-4-5: three common chords
        'Dm G C Am F Em G Em', // too small a part
        'Dm G Am C Em', // the chords of 2-5-1 in another order
      ]) {
        final found = _find(times(8, loop)).single;
        expect((found.name, found.isSongsOwn), (null, true), reason: loop);
        expect(found.steps, hasLength(loop.split(' ').length), reason: loop);
      }
    });

    test('keeps its numbers when the song plays the heart fewer than 4 times', () {
      expect(_find(times(3, 'F C Dm G C')).single.isSongsOwn, isTrue);
    });

    test('two loops with the same heart are one, with the places of both', () {
      final found = _find('${times(6, 'F C Dm G C')} ${times(8, 'Em Dm G C')}').single;
      expect(found.name, 'twoFiveOne');
      expect(found.stretches, hasLength(14));
    });

    test('keeps its numbers beside a progression with the same name', () {
      final found = _find('${times(8, 'Dm G C')} ${times(6, 'Em F Dm G C')}');
      expect(found.where((progression) => progression.name == 'twoFiveOne'), hasLength(1));
      expect(found.where((progression) => progression.isSongsOwn), hasLength(1));
    });

    test('has the name that the user gave the loop', () {
      final found = findProgressions(
        timelineOf(times(8, 'F C Dm G C')),
        known: [
          ...realKnownProgressions,
          ownProgression('Rainy day loop', ['4', '1', '2m', '5', '1']).asKnown,
        ],
        tuning: const ChordProgressionTuning(),
      );
      expect(_names(found), [('4-1-2-5-1', 'own-rainydayloop')]);
    });
  });

  test('chords of a key in any order get no usual name', () {
    const chords = ['C', 'F', 'G', 'Am', 'Dm', 'Em'];
    for (var seed = 0; seed < 100; seed++) {
      final random = Random(seed);
      final song = <String>[];
      while (song.length < 80) {
        final chord = chords[random.nextInt(chords.length)];
        if (song.isEmpty || song.last != chord) song.add(chord);
      }
      expect(_find(song.join(' ')).where((found) => found.isWellKnown), isEmpty, reason: '$seed');
    }
  });

  group('a progression begins at its first chord', () {
    SongStretch beats(int from, int to) => (start: testBeat * from, end: testBeat * to);

    test('also when the loop before it ends with the same chords', () {
      final found = _find('${times(4, 'C Am F G')} ${times(5, 'C G Am F')}');
      expect(found.first.name, 'axis');
      expect(found.first.stretches, [beats(64, 144)]);
    });

    test('also when a chord of its first round is wrong', () {
      final found = _find('C G D F ${times(5, 'C G Am F')}');
      expect(found.single.stretches, [beats(0, 96)]);
    });
  });
}
