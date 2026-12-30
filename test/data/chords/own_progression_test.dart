import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/chords/chord_timeline.dart';
import 'package:music_player/data/chords/known_progressions.dart' show stepNumber;
import 'package:music_player/data/chords/long_song_chords.dart';
import 'package:music_player/data/chords/own_progression.dart';
import 'package:music_player/data/chords/progression_finder.dart';
import 'package:music_player/data/chords/progression_numbers.dart';
import 'package:music_player/data/config/tuning.dart';

import 'library_progressions_kit.dart';
import 'progression_test_kit.dart';

/// "1 b7 6m 3*", as a step is saved.
List<OwnStep> steps(String text) => [for (final step in text.split(' ')) OwnStep.fromJson(step)!];

OwnProgression own(String text, {String id = 'own-1', String name = 'Rainy day'}) =>
    OwnProgression(id: id, name: name, steps: steps(text), createdAt: DateTime(2026));

List<FoundProgression> findWith(ChordTimeline timeline, List<OwnProgression> own) =>
    findProgressions(
      timeline,
      known: [for (final progression in own) progression.asKnown, ...realKnownProgressions],
      tuning: const ChordProgressionTuning(),
    );

void main() {
  test('steps are saved and written as the user typed them', () {
    final typed = steps('1 b7 #4* 6m');
    expect(ownStepsFromJson([for (final step in typed) step.toJson()]), typed);
    expect(own('1 b7 #4* 6m').numbers, '1-♭7-♯4-6');
    for (final bad in [
      null,
      ['1', '4'],
      ['1', '4', '8'],
      ['1', 4, '5'],
      List.filled(9, '1'),
    ]) {
      expect(ownStepsFromJson(bad), isNull, reason: '$bad');
    }
  });

  test('no progression of the file has an id like an own one', () {
    expect(realKnownProgressions.where((known) => isOwnProgressionId(known.name)), isEmpty);
  });

  group('the check of a typed loop', () {
    OwnLoopCheck check(String text, {List<OwnProgression> mine = const [], String? exceptId}) =>
        checkOwnLoop(
          text.isEmpty ? const [] : steps(text),
          known: realKnownProgressions,
          own: mine,
          exceptId: exceptId,
        );
    int missing(String text) => (check(text) as OwnLoopTooShort).missingSteps;
    String usual(String text) => (check(text) as OwnLoopHasUsualName).progression.name;

    test('too short; the same chord twice in a row and a loop played twice count once', () {
      expect(missing(''), 3);
      expect(missing('1* 4*'), 1);
      expect(missing('1* 1* 5*'), 1);
      expect(missing('1* 5* 1*'), 1);
      expect(missing('1* 4* 1* 4*'), 1);
      expect(missing('1 4* 1*'), 1);
    });

    test('a chord twice in a row, once as Minor or Major: Either is then the other one', () {
      final wanted = [own('1 3 4 4m').asKnown.steps[2], own('1 3 4 4m').asKnown.steps[3]];
      for (final typed in ['1* 3* 4* 4m', '1* 3* 4 4*', '1* 3* 4 4* 4m', '1* 3* 4* 4* 4m']) {
        expect(own(typed).asKnown.steps.skip(2), wanted, reason: typed);
        expect(usual(typed), 'creep', reason: typed);
      }
    });

    test('a usual name, from any starting chord, and where the user said "Either"', () {
      expect(usual('1* 5* 6* 4*'), 'axis');
      expect(usual('4* 1* 5* 6*'), 'axis');
      expect(usual('1 5 6m 4 1 5 6m 4'), 'axis');
      expect(usual('5* 4* 3* 6*'), 'andalusian');
      expect(usual('5* 4* 3m 6*'), 'lament');
      expect(usual('4* 7* 3* 6* 2*'), 'circleOfFifths');
      expect(usual('1* 4* 1* 5* 4*'), 'twelveBarBlues');
    });

    test('free: other chords, and the common loops without a name', () {
      expect(check('1 5 6 4'), isA<OwnLoopIsFree>());
      expect(check('1* b7* b6* 5*'), isA<OwnLoopIsFree>());
      expect(check('4* 5* 6m'), isA<OwnLoopIsFree>());
    });

    test('one the user has, but not the one being edited', () {
      final mine = [own('1* b7* b6* 5*')];
      expect((check('b6 5 1 b7', mine: mine) as OwnLoopIsYoursAlready).progression, mine.single);
      expect(check('b6 5 1 b7', mine: mine, exceptId: 'own-1'), isA<OwnLoopIsFree>());
    });

    test('one the user has from before its loop had a usual name is named as theirs', () {
      final mine = [own('1 3 4 4m')];
      final typed = check('1* 3* 4* 4m', mine: mine) as OwnLoopIsYoursAlready;
      expect(typed.progression, mine.single);
    });

    test(
      'one from before its loop had a usual name can still be renamed, but not turned into another',
      () {
        final mine = [own('1 3 4 4m')];
        expect(check('1 3 4 4m', mine: mine, exceptId: 'own-1'), isA<OwnLoopIsFree>());
        expect(check('1 5 6m 4', mine: mine, exceptId: 'own-1'), isA<OwnLoopHasUsualName>());
      },
    );
  });

  group('in a song', () {
    test('counts from the key a fifth away when the chords fit that one clearly better', () {
      // C major, read as G major.
      final timeline = timelineOf(times(8, 'C Dm Em G'), key: 7);
      final mine = own('1 2m 3m 5');
      final found = findWith(timeline, [mine]).single;
      expect((found.name, found.keyMove, found.isWellKnown), (mine.id, 5, false));
      final numbers = SongStepNumbers.of(timeline, songKey: null)!;
      expect(numbers.numbersOf(found).join('-'), '1-2-3-5');
      expect(numbers.keyOf(found).root, 0);

      // Typed as counted from G, it is in the song's own key.
      final fromG = findWith(timeline, [own('4 5m 6m 1')]).single;
      expect((fromG.name, fromG.keyMove), ('own-1', 0));
      // Without it the song has none, and a loop that is not the user's stays without numbers.
      expect(findWith(timeline, const []), isEmpty);
      expect(findWith(timeline, [own('1 3m 4 5')]), isEmpty);
    });

    test('a usual name in that other key stays beside it', () {
      final timeline = timelineOf('${times(8, 'Gm C F Dm')} ${times(8, 'F Gm Am C')}');
      final found = findWith(timeline, [own('1 2m 3m 5')]);
      expect({for (final one in found) (one.name, one.keyMove)}, {('turnaround', 5), ('own-1', 5)});
    });

    test('is detected from any starting chord, also with chords outside the key', () {
      final mine = [own('1* b7* b6* 5*')];
      for (final song in ['C B♭ A♭ G', 'A♭ G C B♭']) {
        final found = findWith(timelineOf(times(8, song)), mine).single;
        expect(found.name, 'own-1');
        expect(found.numbers, '1-♭7-♭6-5');
        expect(found.share, greaterThan(0.9));
      }
    });

    test('in a minor key it is counted from the major key with the same notes', () {
      final song = timelineOf(times(8, 'Am Dm F G'), key: 9, isMinor: true);
      expect(findWith(song, [own('6* 2* 4* 5*')]).single.name, 'own-1');
    });

    test('Major and Minor are kept to, Either takes both and shows what the song plays', () {
      final song = timelineOf(times(8, 'C Em F Dm'));
      expect(findWith(song, [own('1 3 4 2')]).map((found) => found.name), isNot(contains('own-1')));
      expect(findWith(song, [own('1 3m 4 2m')]).single.name, 'own-1');
      final major = findWith(timelineOf(times(8, 'C E F D')), [own('1* 3* 4* 2*')]).single;
      expect(major.name, 'own-1');
      expect(major.steps.map((step) => step.isMinor), everyElement(isFalse));
    });

    test('a common loop without a name keeps its id beside the own one', () {
      final found = findWith(timelineOf(times(12, 'F G Am')), [own('4* 5* 6m')]).single;
      expect(found.ids, ['own-1', 'loop-4-5-6m']);
    });

    test('it is found beside a loop with a usual name', () {
      final song = timelineOf('${times(6, 'C G Am F')} ${times(6, 'C B♭ A♭ G')}');
      expect(findWith(song, [own('1* b7* b6* 5*')]).map((found) => found.name).toSet(), {
        'axis',
        'own-1',
      });
    });

    test('keeps its songs when a new version of the list knows its loop too', () {
      final song = timelineOf(times(8, 'C E F Fm'));
      expect(findIn(song).single.name, 'creep');
      expect(findWith(song, [own('1 3 4 4m')]).single.name, 'own-1');
      expect(findWith(song, [own('4 4m 1 3')]).single.name, 'own-1');
      expect(findWith(song, [own('1* b7* b6* 5*')]).single.name, 'creep');
    });

    test('works in the background, as for a long song', () async {
      final result = await progressionsInBackground(
        timelineOf(times(8, 'C B♭ A♭ G')),
        known: [own('1* b7* b6* 5*').asKnown, ...realKnownProgressions],
        tuning: const ChordProgressionTuning(),
      );
      expect(result.found.single.name, 'own-1');
    });

    test('never takes a song away from a usual name', () {
      final random = Random(7);
      const numbers = ['1', '2', '3', '4', '5', '6', 'b7'];
      const qualities = ['', 'm', '*', '*'];
      var usualNames = 0;
      var ownNames = 0;
      for (var song = 0; song < 600; song++) {
        final text = madeUpSong(random, realKnownProgressions);
        final timeline = timelineOf(text);
        final before = findIn(timeline);
        // The loops of the song itself without a usual name, and some others.
        final mine = <OwnProgression>[
          for (final (index, found) in before.where((found) => !found.isWellKnown).indexed)
            own(
              [
                for (final step in found.steps)
                  '${stepNumber(step.semitones).replaceFirst('♭', 'b')}${step.isMinor ? 'm' : ''}',
              ].join(' '),
              id: 'own-of-song-$index',
            ),
        ];
        while (mine.length < 5) {
          final typed = [
            for (var i = 3 + random.nextInt(3); i > 0; i--)
              numbers[random.nextInt(numbers.length)] + qualities[random.nextInt(qualities.length)],
          ].join(' ');
          final check = checkOwnLoop(steps(typed), known: realKnownProgressions, own: mine);
          if (check is OwnLoopIsFree) mine.add(own(typed, id: 'own-${mine.length}'));
        }
        final usualBefore = before.where((found) => found.isWellKnown);
        final after = findWith(timeline, mine);
        final kept = after.where((found) => found.isWellKnown);
        expect(
          [for (final found in kept) (found.name, found.stretches.first)],
          [for (final found in usualBefore) (found.name, found.stretches.first)],
          reason: '$text with ${mine.map((own) => own.numbers)}',
        );
        usualNames += usualBefore.length;
        ownNames += after.where((found) => isOwnProgressionId(found.name ?? '')).length;
      }
      expect(usualNames, greaterThan(100));
      expect(ownNames, greaterThan(50));
    });
  });
}
