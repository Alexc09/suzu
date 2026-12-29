import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/chords/chord_names.dart';
import 'package:music_player/data/chords/known_progressions.dart';
import 'package:music_player/data/chords/progression_numbers.dart';

import 'library_progressions_kit.dart';
import 'progression_test_kit.dart';

/// The numbers and the name of [loop], eight times, on the screen.
(String, String?) _shown(String loop, {int key = 0, bool isMinor = false, ChordKey? songKey}) {
  final timeline = timelineOf(times(8, loop), key: key, isMinor: isMinor);
  final numbers = SongStepNumbers.of(timeline, songKey: songKey)!;
  final found = numbers.inUsualOrder(findIn(timeline).single, realKnownProgressions);
  return (numbers.numbersOf(found).join('-'), found.name);
}

void main() {
  test('steps in major and in minor', () {
    String all({required bool isMinor}) => [
      for (var semitones = 0; semitones < 12; semitones++) stepNumber(semitones, isMinor: isMinor),
    ].join(' ');
    expect(all(isMinor: false), '1 ♭2 2 ♭3 3 4 ♭5 5 ♭6 6 ♭7 7');
    expect(all(isMinor: true), '1 ♭2 2 3 ♯3 4 ♭5 5 6 ♯6 7 ♯7');
  });

  test('a minor key counts from its own first note, and starts there where that is usual', () {
    for (final (loop, numbers, name) in [
      ('Cm A♭ E♭ B♭', '1-6-3-7', 'axis'),
      ('E♭ B♭ Cm A♭', '1-6-3-7', 'axis'),
      ('Cm A♭ B♭ E♭', '1-6-7-3', 'komuro'),
      ('Cm B♭ A♭ G', '1-7-6-5', 'andalusian'),
      ('A♭ G7 Cm E♭', '6-5-1-3', 'justTheTwoOfUs'),
      ('A♭ B♭ Gm Cm', '6-7-5-1', 'royalRoad'),
      ('E♭ Cm Fm B♭', '3-1-4-7', 'turnaround'),
      ('Cm Fm B♭ E♭ A♭ Ddim G7', '1-4-7-3-6-2-5', 'circleOfFifths'),
      ('A♭ B♭ Cm E♭', '6-7-1-3', 'hopscotch'),
      ('A♭ B♭ C', '6-7-1', 'marioCadence'),
      ('Dm7-5 G7 Cm', '2-5-1', 'minorTwoFiveOne'),
      ('Cm B♭ A♭ B♭', '1-7-6-7', 'aeolianShuttle'),
      ('Cm B♭ A♭ Gm', '1-7-6-5', 'lament'),
      ('A♭ E♭ B♭ F C', '6-3-7-4-1', 'extendedPlagal'),
      ('Cm:16 Fm:8 Cm:8 A♭ G7 Cm:8', '1-4-1-6-5', 'minorBlues'),
    ]) {
      expect(_shown(loop, isMinor: true), (numbers, name), reason: loop);
    }
  });

  test('a chain and a phrase go from 1 in a minor key too', () {
    expect(_shown('Fm B♭ E♭ A♭ Ddim G7 Cm', isMinor: true), ('1-4-7-3-6-2-5', 'circleOfFifths'));
    expect(_shown('Fm Gm A♭ Fm E♭ B♭ Cm A♭ Gm', isMinor: true), ('1-6-3-7', 'axis'));
  });

  test('a common loop without a usual name is written as in the list', () {
    const id = 'loop-6m-5-4-1';
    expect(_shown('Cm B♭ A♭ E♭', isMinor: true), ('1-7-6-3', id));
    expect(_shown('A♭ E♭ Cm B♭', isMinor: true), ('1-7-6-3', id));
    expect(_shown('F C Am G'), ('6-5-4-1', id));
  });

  test('the list has every form that a song shows, from any starting chord', () {
    final known = realKnownProgressions;
    for (final progression in known) {
      final chords = songOf(progression).split(' ');
      for (var start = 0; start < chords.length; start++) {
        final song = timelineOf(times(8, [...chords.skip(start), ...chords.take(start)].join(' ')));
        for (final key in const [ChordKey(0), ChordKey(9, isMinor: true)]) {
          final numbers = SongStepNumbers.of(song, songKey: key)!;
          for (final found in findIn(song)) {
            final shown = numbers.numbersOf(numbers.inUsualOrder(found, known)).join('-');
            // Outside the key of a minor song the list leaves some out.
            if (key.isMinor && shown.contains(RegExp('[♭♯]'))) continue;
            // Without a name it is not sure which one it is.
            final names = found.name == null ? known.map((other) => other.name) : [found.name!];
            final inList = [
              for (final name in names)
                for (final form in switch (progressionFormsOf(name, known)) {
                  (:final major, :final minor) => key.isMinor ? minor : major,
                })
                  form.join('-'),
            ];
            expect(inList, contains(shown), reason: '${progression.numbers} from $start, $key');
          }
        }
      }
    }
  });

  test('one form for each progression, and one more only for more or other chords', () {
    for (final (name, major, minor) in [
      ('axis', '1-5-6-4', '1-6-3-7'),
      ('fifties', '1-6-4-5', '3-1-6-7'),
      ('komuro', '6-4-5-1', '1-6-7-3'),
      ('turnaround', '1-6-2-5 3-6-2-5', '3-1-4-7 5-1-4-7'),
      ('royalRoad', '4-5-3-6 4-5-3-6-2-5-1', '6-7-5-1 6-7-5-1-4-7-3'),
      ('circleOfFifths', '6-2-5-1 1-4-7-3-6-2-5', '1-4-7-3 1-4-7-3-6-2-5'),
      ('twoFiveOne', '2-5-1', '4-7-3'),
      ('minorTwoFiveOne', '7-3-6', '2-5-1'),
      ('mixolydian', '1-♭7-4', ''),
      ('loop-1-4-6m-5', '1-4-6-5', '1-7-3-6'),
    ]) {
      final forms = progressionFormsOf(name, realKnownProgressions);
      String text(List<List<String>> forms) => forms.map((form) => form.join('-')).join(' ');
      expect((text(forms.major), text(forms.minor)), (major, minor), reason: name);
    }
  });

  test('no progression is in the list a second time only from another chord', () {
    for (final name in {for (final known in realKnownProgressions) known.name}) {
      final (:major, :minor) = progressionFormsOf(name, realKnownProgressions);
      for (final forms in [major, minor]) {
        final loops = {
          for (final form in forms)
            ([
              for (var start = 0; start < form.length; start++)
                [...form.skip(start), ...form.take(start)].join('-'),
            ]..sort()).first,
        };
        expect(loops, hasLength(forms.length), reason: '$name: $forms');
      }
    }
  });

  test('the key shown for the song counts, whatever key was found with the chords', () {
    const loop = 'C G Am F';
    expect(_shown(loop), ('1-5-6-4', 'axis'));
    expect(_shown(loop, songKey: const ChordKey(9, isMinor: true)), ('1-6-3-7', 'axis'));
    expect(_shown(loop, key: 9, isMinor: true, songKey: const ChordKey(0)).$1, '1-5-6-4');
    expect(_shown(loop, songKey: const ChordKey(0, isMinor: true)).$1, '1-5-♯6-4');
    expect(_shown(loop, songKey: const ChordKey(7)).$1, '4-1-2-♭7');
  });

  test('reads key tags', () {
    for (final (tag, root, isMinor) in [
      ('C major', 0, false),
      ('C# minor', 1, true),
      ('Eb minor', 3, true),
      ('Cb major', 11, false),
    ]) {
      final key = ChordKey.ofTag(tag)!;
      expect((key.root, key.isMinor), (root, isMinor), reason: tag);
    }
    for (final tag in [null, '', 'H major', 'C', 'C dorian']) {
      expect(ChordKey.ofTag(tag), isNull);
    }
  });

  test('says which chords are in the key that the numbers count from', () {
    final timeline = timelineOf(times(6, 'Am G D'), key: 2);
    const steps = [(semitones: 7, isMinor: true), (semitones: 5, isMinor: false)];
    List<bool> inKey(ChordKey? songKey) =>
        steps.map(SongStepNumbers.of(timeline, songKey: songKey)!.isInKey).toList();
    expect(inKey(null), [false, true]);
    expect(inKey(const ChordKey(7, isMinor: false)), [true, true]);
    expect(inKey(const ChordKey(4, isMinor: true)), [true, true]);
  });
}
