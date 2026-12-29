import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/chords/chord_names.dart';
import 'package:music_player/data/chords/progression_numbers.dart';
import 'package:music_player/data/chords/progression_steps.dart';

import 'progression_test_kit.dart';

void main() {
  int moveOf(String chords, {int? key = 0, bool isMinor = false}) =>
      keyMoveOf(timelineOf(chords, key: key, isMinor: isMinor));

  test('chords that fit the key a fifth away clearly better point to it', () {
    // 2-5-1-6 in F, and in G.
    expect(moveOf(times(8, 'Gm C F Dm')), 5);
    expect(moveOf(times(8, 'Am D G Em')), 7);
    expect(moveOf(times(8, 'Gm C F Dm'), key: 9, isMinor: true), 5);
    // B flat is 1 chord of 11, so F fits 9% better; as 1 of 10 it is 10%.
    expect(moveOf('C F Am Dm C F Am Dm C F B♭'), 0);
    expect(moveOf('C F Am Dm C F Am Dm C B♭'), 5);
    // E major leads to A minor.
    expect(moveOf(times(4, 'Dm E Am F')), 0);
    expect(moveOf(times(4, 'Gm C F Dm'), key: null), 0);
  });

  test('a song with a name in its own key keeps it, also with a borrowed chord', () {
    final found = findIn(timelineOf(times(8, 'C B♭ F'))).single;
    expect((found.name, found.numbers, found.keyMove), ('mixolydian', '1-♭7-4', 0));
  });

  test('a loop that has no usual name in the other key either stays outside the key', () {
    final timeline = timelineOf(times(8, 'Gm F B♭ C'));
    expect(keyMoveOf(timeline), 5);
    expect(findIn(timeline), isEmpty);
    expect(isOutsideKey(timeline), isTrue);
  });

  test('the name, the numbers and the chords all count from the same first note', () {
    (String, String?, ChordKey) shown({ChordKey? songKey}) {
      final timeline = timelineOf(times(8, 'Gm C F Dm'));
      final numbers = SongStepNumbers.of(timeline, songKey: songKey)!;
      final found = findIn(timeline).single;
      // The chords themselves: F, D, G, C above the C of the song's key, from the 1 of F.
      expect(found.steps.map((step) => step.semitones), [5, 2, 7, 0]);
      return (numbers.numbersOf(found).join('-'), found.name, numbers.keyOf(found));
    }

    final (numbers, name, key) = shown();
    expect((numbers, name, key.root), ('1-6-2-5', 'turnaround', 5));
    expect(shown(songKey: const ChordKey(0)).$1, '1-6-2-5');
    expect(shown(songKey: const ChordKey(9, isMinor: true)).$1, '3-1-4-7');
    // Another key in Song info counts as it is.
    expect(shown(songKey: const ChordKey(7)).$1, '♭7-5-1-4');
  });
}
