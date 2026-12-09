import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/chords/chord_timeline.dart';
import 'package:music_player/data/lyrics/lyrics_models.dart';
import 'package:music_player/features/now_playing/lyrics/lyric_chord_names.dart';
import 'package:music_player/features/now_playing/lyrics/lyric_chords.dart';

import '../../core/ui_test_kit.dart';
import 'chords_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  final timeline = ChordTimeline.of(usualChords, const Duration(seconds: 200))!;
  List<(String, List<int>)> above(LyricLineChords line) => [
    for (final (:word, :chords) in line.pieces) (word.text, chords),
  ];

  test('a chord is above the word sung when it really starts, or after the last word', () {
    const line = LyricLine(
      startMs: 5000,
      endMs: 10000,
      text: 'One two',
      words: [
        LyricWord(text: 'One ', startMs: 5000, endMs: 5750),
        LyricWord(text: 'two', startMs: 5750, endMs: 7500),
      ],
    );
    final chords = chordsInLine(line, timeline, endMs: 10000);
    expect(above(chords).map((piece) => piece.$2.join()), ['', '3']);
    expect(chords.tail, [4]);
  });

  test('without word times the letters share the line’s time, also without spaces', () {
    const spaced = LyricLine(startMs: 4000, endMs: 8000, text: 'aaa bbb ccc');
    expect(above(chordsInLine(spaced, timeline, endMs: 8000)).map((piece) => piece.$2.join()), [
      '2',
      '3',
      '',
    ]);
    const japanese = LyricLine(startMs: 4000, endMs: 8000, text: 'あいうえ');
    expect(above(chordsInLine(japanese, timeline, endMs: 8000)).map((piece) => piece.$2.join()), [
      '2',
      '3',
      '',
      '',
    ]);
  });

  test('a chord just before a line or word belongs to it, not to the one before', () {
    // Chord 3 starts at 5750.
    expect(timeline.items[3].chord.start, const Duration(milliseconds: 5750));
    const before = LyricLine(startMs: 5300, endMs: 5760, text: 'aaa');
    const after = LyricLine(
      startMs: 5760,
      endMs: 7000,
      text: 'One two',
      words: [
        LyricWord(text: 'One ', startMs: 5760, endMs: 6500),
        LyricWord(text: 'two', startMs: 6500, endMs: 7000),
      ],
    );
    final ended = chordsInLine(before, timeline, endMs: 5760);
    expect([...ended.pieces.expand((piece) => piece.chords), ...ended.tail], isEmpty);
    expect(above(chordsInLine(after, timeline, endMs: 7000)).map((piece) => piece.$2.join()), [
      '3',
      '',
    ]);
    const words = LyricLine(
      startMs: 5000,
      endMs: 7000,
      text: 'One two',
      words: [
        LyricWord(text: 'One ', startMs: 5000, endMs: 5760),
        LyricWord(text: 'two', startMs: 5760, endMs: 7000),
      ],
    );
    expect(above(chordsInLine(words, timeline, endMs: 7000)).map((piece) => piece.$2.join()), [
      '',
      '3',
    ]);
  });

  test('a gap has its chords in one row, parts without a chord have no name', () {
    const gap = LyricLine.gap(startMs: 0, endMs: 6000);
    expect(chordsInLine(gap, timeline, endMs: 6000).tail, [1, 2, 3]);
  });

  final chip = find.widgetWithText(FilterChip, 'With chords');
  Future<void> openLyrics(WidgetTester tester, ChordsKit kit) async {
    await tester.tap(find.text('Lyrics'));
    await kit.settle();
  }

  testWidgets('the chip shows the names and is remembered', (tester) async {
    usePhoneWindow(tester);
    final kit = ChordsKit(tester);
    await kit.open(chords: usualChords, positionMs: 6500, opensChords: false, lrc: madeUpLrc);
    await openLyrics(tester, kit);
    expect(find.byType(LyricChordNames), findsNothing);
    await tester.tap(chip);
    await kit.settle();
    expect(find.byType(LyricChordNames), findsWidgets);
    expect(kit.settings.isWithLyrics, isTrue);
    await kit.close();
  });

  testWidgets('no chip before the analysis, for lyrics without times, or with chords off', (
    tester,
  ) async {
    usePhoneWindow(tester);
    for (final (chords, lrc, isOn) in [
      (null, madeUpLrc, true),
      (usualChords, 'Words without any times', true),
      (usualChords, madeUpLrc, false),
    ]) {
      final kit = ChordsKit(tester);
      await kit.open(
        chords: chords,
        opensChords: false,
        lrc: lrc,
        isOn: isOn,
        saved: {'chords.isWithLyrics': true},
      );
      await openLyrics(tester, kit);
      expect(chip, findsNothing);
      expect(find.byType(LyricChordNames), findsNothing);
      await kit.close();
    }
  });

  for (final (:name, :brightness, :textScale) in themeVariants) {
    testWidgets('lyrics with chords fit, $name', (tester) async {
      usePhoneWindow(tester, size: const Size(360, 800));
      final kit = ChordsKit(tester);
      await kit.open(
        chords: usualChords,
        positionMs: 6500,
        opensChords: false,
        lrc: madeUpLrc,
        brightness: brightness,
        textScale: textScale,
        saved: {'chords.isWithLyrics': true},
      );
      await openLyrics(tester, kit);
      expect(find.byType(LyricChordNames), findsWidgets);
      expect(tester.takeException(), isNull);
      await kit.close();
    });
  }
}
