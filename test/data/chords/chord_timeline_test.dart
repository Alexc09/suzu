import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/chords/chord_timeline.dart';
import 'package:music_player/data/chords/song_chords_codec.dart';
import 'package:music_player/platform/models.dart';

Duration ms(int value) => Duration(milliseconds: value);

SongChord chord(int startMs, int endMs, int? root, [String quality = '']) =>
    SongChord(start: ms(startMs), end: ms(endMs), rootPitchClass: root, quality: quality);

/// Beats every half second.
ChordTimeline? timeline(List<SongChord> chords, {int lengthMs = 10000, List<Duration>? beats}) =>
    ChordTimeline.of(
      SongChords(
        model: ChordModel.fast,
        chords: chords,
        beats: beats ?? [for (var at = 0; at < lengthMs; at += 500) ms(at)],
      ),
      ms(lengthMs),
    );

List<(int?, int, int)> laid(ChordTimeline timeline) => [
  for (final item in timeline.items) (item.chord.rootPitchClass, item.firstBox, item.boxCount),
];

void expectWhole(ChordTimeline timeline, int lengthMs) {
  expect(timeline.items.first.chord.start, Duration.zero);
  expect(timeline.items.last.chord.end, ms(lengthMs));
  for (var i = 0; i < timeline.items.length; i++) {
    final item = timeline.items[i];
    expect(item.boxCount, greaterThanOrEqualTo(0));
    expect(item.chord.end, greaterThan(item.chord.start));
    if (i > 0) {
      expect(item.chord.start, timeline.items[i - 1].chord.end);
      expect(item.firstBox, timeline.items[i - 1].endBox);
    }
  }
  expect(timeline.items.last.endBox, timeline.beatCount);
}

void main() {
  test('the table has chords in their nearest boxes, holes and the end have no chord', () {
    final song = timeline([chord(980, 3040, 0), chord(3040, 5000, 7), chord(6000, 8000, 7)])!;
    expect(laid(song), [
      (null, 0, 2),
      (0, 2, 4),
      (7, 6, 4),
      (null, 10, 2),
      (7, 12, 4),
      (null, 16, 4),
    ]);
    expectWhole(song, 10000);
  });

  test('of two chords with one start the last one is shown, also in a long song', () {
    const pairCount = 40;
    final song = timeline([
      for (var i = 0; i < pairCount; i++) ...[
        chord(i * 1000, (i + 1) * 1000, 11),
        chord(i * 1000, (i + 1) * 1000, i.isEven ? 0 : 7),
      ],
    ], lengthMs: pairCount * 1000)!;
    expect(
      [for (final item in song.items) item.chord.rootPitchClass],
      [for (var i = 0; i < pairCount; i++) i.isEven ? 0 : 7],
    );
  });

  test('the chord and the beat at a time', () {
    final song = timeline([chord(1000, 3000, 0), chord(3000, 8000, 7)])!;
    expect(song.indexAt(ms(0)), 0);
    expect(song.indexAt(ms(2999)), 1);
    expect(song.indexAt(ms(3000)), 2);
    expect(song.indexAt(ms(99999)), 3);
    expect(song.beatAt(ms(3250)), 6.5);
    expect(song.beatAt(ms(99999)), song.beatCount);
    expect(song.nextOf(0)!.chord.rootPitchClass, 0);
    expect(song.nextOf(2), isNull, reason: 'the silence at the end is not next');
  });

  test('a change between two beats happens at its real time', () {
    // Beats every 500 ms: G starts on 2.5, F on 3, and A lasts less than a quarter of a beat.
    final song = timeline([
      chord(0, 1250, 0),
      chord(1250, 1500, 7),
      chord(1500, 4900, 5),
      chord(4900, 5000, 9),
      chord(5000, 10000, 2),
    ])!;
    expect([for (final item in song.items) item.chord.rootPitchClass], [0, 7, 5, 2]);
    expect([for (final item in song.items) item.startBeat], [0, 2.5, 3, 10]);
    expect(song.items[1].chord.start, ms(1250));
    expect(song.items[1].beats, 0.5);
    expect(song.indexAt(ms(1249)), 0);
    expect(song.indexAt(ms(1250)), 1);
    expect(song.nextOf(0)!.chord.start, ms(1250));
    expect(laid(song), [(0, 0, 2), (7, 2, 1), (5, 3, 7), (2, 10, 10)]);
    expectWhole(song, 10000);
  });

  test(
    'in a steady song every bar of the table takes the same time, though the beats were heard unevenly',
    () {
      // Beats every half second from 2 s, each 0 to 30 ms late; chords every 2 s.
      final song = timeline(
        [for (var at = 0; at < 60000; at += 2000) chord(at, at + 2000, at ~/ 2000 % 12)],
        lengthMs: 60000,
        beats: [for (var i = 0; i < 116; i++) ms(2000 + 500 * i + (i * 7) % 31)],
      )!;
      final bars = [
        for (var beat = 4; beat + 4 < song.beatCount; beat += 4)
          (song.timeOfBeat(beat + 4) - song.timeOfBeat(beat)).inMicroseconds,
      ];
      expect(
        bars.reduce((a, b) => a > b ? a : b) - bars.reduce((a, b) => a < b ? a : b),
        lessThan(10),
      );
      expect(
        song.timeOfBeat(1),
        lessThan(ms(750)),
        reason: 'the tempo goes on before the first heard beat',
      );
    },
  );

  test('the same chord twice in a row is one', () {
    expect(laid(timeline([chord(0, 5000, 2), chord(5000, 10000, 2)])!), [(2, 0, 20)]);
  });

  test('wrong input never breaks it', () {
    expect(timeline([]), isNull);
    expect(timeline([chord(0, 10000, null)]), isNull);
    expect(timeline([chord(500, 400, 3)]), isNull);
    final hundreds = [for (var i = 0; i < 300; i++) chord(i * 200, i * 200 + 200, i % 12)];
    for (final beats in [
      <Duration>[],
      [ms(3000)],
      [ms(-5), ms(100), ms(101), ms(102), ms(20000), ms(999999)],
      null,
    ]) {
      expectWhole(timeline(hundreds, lengthMs: 60000, beats: beats)!, 60000);
      // Out of order, overlapping, longer than the song.
      expectWhole(
        timeline([chord(5000, 99999, 4), chord(0, 7000, 1)], lengthMs: 10100, beats: beats)!,
        10100,
      );
    }
    expectWhole(timeline([chord(0, 4000, 4)], lengthMs: 0, beats: [])!, 4000);
  });

  test('saved chords come back the same; damaged text reads as not analysed', () {
    final song = SongChords(
      model: ChordModel.detailed,
      chords: [chord(0, 500, null), chord(500, 900, 3, 'm7(9)')],
      beats: [ms(100), ms(600)],
      keyPitchClass: 3,
      isMinorKey: true,
    );
    expect(songChordsFromJsonText(songChordsToJsonText(song), ChordModel.detailed), song);
    for (final text in ['', '{}', '[]', '{"key":1,"minor":false,"beats":["a"],"chords":[]}']) {
      expect(songChordsFromJsonText(text, ChordModel.fast), isNull, reason: text);
    }
  });
}
