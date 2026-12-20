import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/chords/known_progressions.dart';

void main() {
  test('the shipped file has no problems, and every loop only once', () {
    final result = KnownProgressions.parse(File(KnownProgressions.assetPath).readAsStringSync());
    expect(result.problems, isEmpty);
    expect(result.progressions, isNotEmpty);
    final rows = [
      for (final known in result.progressions) '${known.steps} ${known.isChain} ${known.bars}',
    ];
    expect(rows.toSet(), hasLength(rows.length));
    for (final known in result.progressions) {
      expect(known.steps.length, inInclusiveRange(3, 8), reason: known.name);
    }
  });

  test('reads major, minor, either and flat steps', () {
    final known = KnownProgressions.parse(
      '{"version": 1, "progressions": [{"name": "x", "steps": ["1", "6m", "3*", "b7"]}]}',
    ).progressions.single;
    expect(known.steps, [
      (semitones: 0, isMinor: false),
      (semitones: 9, isMinor: true),
      (semitones: 4, isMinor: null),
      (semitones: 10, isMinor: false),
    ]);
  });

  test('a bad file or entry never throws', () {
    for (final text in ['', '[]', '{"version": 2}', '{"version": 1, "progressions": 3}']) {
      final result = KnownProgressions.parse(text);
      expect(result.progressions, isEmpty);
      expect(result.problems, hasLength(1));
    }
    final result = KnownProgressions.parse('''
{"version": 1, "progressions": [
  {"name": "good", "steps": ["1", "4", "5"]},
  {"name": "", "steps": ["1", "4", "5"]},
  {"name": "step", "steps": ["1", "4", "8"]},
  {"name": "short", "steps": ["1", "4"]},
  {"name": "bars", "steps": ["1", "4", "5"], "bars": [1, 2]},
  7
]}''');
    expect(result.progressions.single.name, 'good');
    expect(result.problems, hasLength(5));
  });
}
