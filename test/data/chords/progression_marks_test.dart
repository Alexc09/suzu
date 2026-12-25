import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/chords/progression_finder.dart';
import 'package:music_player/data/chords/progression_marks.dart';
import 'package:music_player/data/chords/progression_times.dart';

import 'progression_test_kit.dart';

final _verse = times(4, 'C Am Dm G');
final _chorus = times(4, 'F G Em Am');

/// [chords] with their progressions; a break of up to 8 beats is short. [lengthInBeats]: the song as
/// it is now.
({ProgressionMarks marks, List<FoundProgression> found}) _marksOf(
  String chords, {
  num? lengthInBeats,
}) {
  final timeline = timelineOf(chords);
  final found = findIn(timeline);
  return (
    marks: ProgressionMarks(
      ProgressionTimes.of(timeline, found, longestBreakBeats: 8),
      songLength: lengthInBeats == null
          ? timeline.timeOfBeat(timeline.beatCount)
          : testBeat * lengthInBeats,
    ),
    found: found,
  );
}

SongStretch _seconds(num start, num end) => (
  start: Duration(milliseconds: (start * 1000).round()),
  end: Duration(milliseconds: (end * 1000).round()),
);

MarkGeometry _line(List<SongStretch> places) =>
    MarkGeometry(places, songLength: const Duration(seconds: 100), width: 300, minMarkWidth: 10);

void main() {
  group('places', () {
    test('each progression has its own, in order', () {
      final (:marks, :found) = _marksOf('$_verse $_chorus $_verse');
      expect(marks.placesOf(found[0]), [
        (start: Duration.zero, end: testBeat * 64),
        (start: testBeat * 128, end: testBeat * 192),
      ]);
      expect(marks.placesOf(found[1]), [(start: testBeat * 64, end: testBeat * 128)]);
    });

    test('a phrase has one for each round, and none plays between them', () {
      final (:marks, :found) = _marksOf(times(4, 'Am C Em F C F Dm G C'));
      expect(marks.placesOf(found.single), [
        for (var i = 0; i < 4; i++) (start: testBeat * (36 * i + 24), end: testBeat * 36 * (i + 1)),
      ]);
      expect(marks.playingAt(testBeat * 60), (progression: found.single, index: 1));
      expect(marks.playingAt(testBeat * 71.9), (progression: found.single, index: 1));
      expect(marks.playingAt(testBeat * 72), isNull);
    });

    test('none lies beyond the end of the song', () {
      final (:marks, :found) = _marksOf('$_verse $_chorus $_verse', lengthInBeats: 100);
      expect(marks.placesOf(found[0]), [(start: Duration.zero, end: testBeat * 64)]);
      expect(marks.placesOf(found[1]), [(start: testBeat * 64, end: testBeat * 100)]);
    });
  });

  group('the place playing now', () {
    test('starts exactly at the place', () {
      final (:marks, :found) = _marksOf('$_verse $_chorus $_verse');
      expect(marks.playingAt(testBeat * 128 - const Duration(microseconds: 1)), (
        progression: found[1],
        index: 0,
      ));
      expect(marks.playingAt(testBeat * 128), (progression: found[0], index: 1));
    });

    test('keeps through a short break, and ends in a longer one', () {
      final (marks: short, found: inShort) = _marksOf('$_verse E♭m D♭ $_verse');
      expect(short.playingAt(testBeat * 71.9), (progression: inShort[0], index: 0));
      expect(short.playingAt(testBeat * 72), (progression: inShort[0], index: 1));
      final (marks: long, found: _) = _marksOf('$_verse E♭m D♭ B $_verse');
      expect(long.playingAt(testBeat * 64), isNull);
    });

    test('is none before the first one starts', () {
      final (:marks, :found) = _marksOf('E♭m D♭ $_verse $_verse');
      expect(marks.playingAt(Duration.zero), isNull);
      expect(marks.playingAt(testBeat * 8), (progression: found[0], index: 0));
    });
  });

  group('a tap on the line', () {
    test('means the nearest mark, also before the first and after the last', () {
      final line = _line([_seconds(10, 20), _seconds(50, 60)]);
      expect(line.marks, [(left: 30, right: 60), (left: 150, right: 180)]);
      expect([0, 45, 104, 106, 165, 300].map((x) => line.nearestTo(x.toDouble())), [
        0,
        0,
        0,
        1,
        1,
        1,
      ]);
    });

    test('between two marks closer than a finger the nearest one wins', () {
      // 60 to 70, and 74 to 84.
      final line = _line([_seconds(20, 21), _seconds(74 / 3, 26)]);
      expect(line.nearestTo(71), 0);
      expect(line.nearestTo(73), 1);
    });

    test('a single place takes the whole line', () {
      final line = _line([_seconds(40, 50)]);
      expect([line.nearestTo(0), line.nearestTo(300)], [0, 0]);
      expect(line.areaOf(0), (left: 0, right: 300));
    });

    test('a short place at the very end keeps a whole mark on the line', () {
      expect(_line([_seconds(99.5, 100)]).marks.single, (left: 290, right: 300));
    });

    test('many places in an hours-long mix all keep an area with their mark', () {
      final line = _line([for (var i = 0; i < 90; i++) _seconds(97 + i / 30, 97 + (i + 0.5) / 30)]);
      for (var i = 0; i < 90; i++) {
        final (:left, :right) = line.areaOf(i);
        expect(right - left, greaterThanOrEqualTo(9.99));
        expect(left, greaterThanOrEqualTo(0));
        expect(right, lessThanOrEqualTo(300));
      }
    });
  });

  group('the buttons of a screen reader', () {
    /// [count] places of the same length, one after the other over the whole song.
    MarkGeometry evenLine(int count) => MarkGeometry(
      [for (var i = 0; i < count; i++) _seconds(i * 100 / count, (i + 0.5) * 100 / count)],
      songLength: const Duration(seconds: 100),
      width: 300,
      minMarkWidth: 10,
    );

    test('up to the limit each mark has its own, also those that lie on each other', () {
      expect(evenLine(200).groups(mostSingle: 200), [
        for (var i = 0; i < 200; i++) (first: i, last: i),
      ]);
    });

    for (final count in [201, 1600]) {
      test('$count marks: one for each spot, no mark left out, none under a mark wide', () {
        final line = evenLine(count);
        final groups = line.groups(mostSingle: 200);
        expect(groups.length, inInclusiveRange(20, 30));
        expect(groups.first.first, 0);
        expect(groups.last.last, count - 1);
        for (final (index, group) in groups.indexed) {
          if (index > 0) expect(group.first, groups[index - 1].last + 1);
          final (:left, :right) = line.areaOfGroup(group);
          expect(right - left, greaterThanOrEqualTo(9.99));
          expect(left, greaterThanOrEqualTo(0));
          expect(right, lessThanOrEqualTo(300));
        }
      });
    }

    test('over the limit a mark that lies on no other keeps its own', () {
      final line = _line([
        for (var i = 0; i < 100; i++) _seconds(i / 100, (i + 0.5) / 100),
        _seconds(30, 50),
        _seconds(50, 60),
      ]);
      expect(line.groups(mostSingle: 100), [
        (first: 0, last: 99),
        (first: 100, last: 100),
        (first: 101, last: 101),
      ]);
    });
  });
}
