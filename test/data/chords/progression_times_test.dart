import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/chords/progression_times.dart';

import 'progression_test_kit.dart';

const _verse = '1-6-2-5';
const _chorus = '4-5-3-6';
final _verseChords = times(4, 'C Am Dm G');
final _chorusChords = times(4, 'F G Em Am');

/// The numbers shown at a beat of [chords]. A break of up to 8 beats is short here.
String? Function(num beat) _shownIn(String chords) {
  final timeline = timelineOf(chords);
  final shown = ProgressionTimes.of(timeline, findIn(timeline), longestBreakBeats: 8);
  return (beat) => shown.at(testBeat * beat)?.numbers;
}

void main() {
  test('the verse shows its progression, the chorus its own', () {
    final at = _shownIn('$_verseChords $_chorusChords $_verseChords');
    expect(
      [at(0), at(63.9), at(64), at(127.9), at(128), at(191.9)],
      [_verse, _verse, _chorus, _chorus, _verse, _verse],
    );
  });

  test('a short break keeps the progression before it, until the next one', () {
    final same = _shownIn('$_verseChords E♭m D♭ $_verseChords');
    expect([same(63), same(64), same(71.9), same(72)], everyElement(_verse));
    final other = _shownIn('$_verseChords E♭m D♭ $_chorusChords');
    expect([other(64), other(71.9), other(72)], [_verse, _verse, _chorus]);
  });

  test('a longer break shows nothing from its first chord on', () {
    final at = _shownIn('$_verseChords E♭m D♭ B $_verseChords');
    expect([at(63.9), at(64), at(75.9), at(76)], [_verse, null, null, _verse]);
  });

  test('the same limit before the first stretch and after the last', () {
    final short = _shownIn('E♭m D♭ $_verseChords $_verseChords -:8');
    expect([short(0), short(143.9)], [_verse, _verse]);
    final long = _shownIn('E♭m D♭ B $_verseChords $_verseChords -:9');
    expect(
      [long(0), long(11.9), long(12), long(139.9), long(140)],
      [null, null, _verse, _verse, null],
    );
  });

  test(
    'a phrase shows only while one of its rounds plays, however short the chords in between',
    () {
      final at = _shownIn(times(3, 'Em F Dm G C Am Em Dm G C'));
      const phrase = '2-5-1';
      expect(
        [at(0), at(7.9), at(8), at(19.9), at(20), at(27.9), at(28), at(119.9)],
        [null, null, phrase, phrase, null, null, phrase, phrase],
      );
    },
  );

  test('a song without a progression never shows one', () {
    expect(_shownIn('C Dm F Em G Dm Am Em F Am G F')(4), isNull);
  });

  test(
    'the nearest one fills the parts without: the last one played, before the first the first',
    () {
      final timeline = timelineOf('E♭m D♭ B $_verseChords E♭m D♭ B $_chorusChords -:9');
      final times = ProgressionTimes.of(timeline, findIn(timeline), longestBreakBeats: 8);
      String? nearest(num beat) => times.nearest(testBeat * beat)?.numbers;
      expect([times.at(Duration.zero), times.at(testBeat * 77)], [null, null]);
      expect(
        [nearest(0), nearest(12), nearest(77), nearest(87.9), nearest(88), nearest(160)],
        [_verse, _verse, _verse, _verse, _chorus, _chorus],
      );
    },
  );

  test('a song without a progression has no nearest one', () {
    final timeline = timelineOf('C Dm F Em G Dm Am Em F Am G F');
    final times = ProgressionTimes.of(timeline, findIn(timeline), longestBreakBeats: 8);
    expect(times.nearest(testBeat * 4), isNull);
  });
}
