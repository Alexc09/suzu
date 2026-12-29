import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/chords/known_progressions.dart';

/// The names of each two entries that fit the same chords with the same lengths: only the first would
/// ever show.
List<String> _sameLoops(List<KnownProgression> known) {
  bool isSame(KnownProgression a, KnownProgression b) =>
      a.isChain == b.isChain &&
      '${a.bars}' == '${b.bars}' &&
      a.steps.length == b.steps.length &&
      Iterable<int>.generate(a.steps.length).every((i) {
        final (one, other) = (a.steps[i], b.steps[i]);
        return one.semitones == other.semitones &&
            (one.isMinor == null || other.isMinor == null || one.isMinor == other.isMinor);
      });
  return [
    for (final (index, one) in known.indexed)
      for (final other in known.skip(index + 1))
        if (isSame(one, other)) '${one.name}, ${other.name}',
  ];
}

void main() {
  test('the shipped file has no problems, and every loop only once', () {
    final result = KnownProgressions.parse(File(KnownProgressions.assetPath).readAsStringSync());
    expect(result.problems, isEmpty);
    expect(result.progressions, isNotEmpty);
    expect(_sameLoops(result.progressions), isEmpty);
    for (final known in result.progressions) {
      expect(known.steps.length, inInclusiveRange(3, 8), reason: known.name);
    }
  });

  test('a loop without a usual name is no other starting point of another entry', () {
    String turned(List<KnownStep> steps, int start) =>
        '${[...steps.skip(start), ...steps.take(start)]}';
    final loops = [
      for (final known in KnownProgressions.parse(
        File(KnownProgressions.assetPath).readAsStringSync(),
      ).progressions)
        if (!known.isChain && known.bars == null) known,
    ];
    final unnamed = loops.where((known) => !known.hasUsualName);
    expect(unnamed, isNotEmpty);
    for (final one in unnamed) {
      expect(one.name, startsWith('loop-'));
      for (final other in loops.where((other) => other != one)) {
        final starts = [for (var i = 0; i < other.steps.length; i++) turned(other.steps, i)];
        expect(starts, isNot(contains('${one.steps}')), reason: '${one.name}, ${other.name}');
      }
    }
  });

  test('two entries for the same chords are found, also when "*" hides it', () {
    List<String> sameIn(String entries) => _sameLoops(
      KnownProgressions.parse('{"version": 1, "progressions": [$entries]}').progressions,
    );
    const loop = '{"name": "a", "group": "pop", "steps": ["1", "6m", "3*"]}';
    expect(sameIn('$loop, {"name": "b", "group": "pop", "steps": ["1", "6*", "3"]}'), ['a, b']);
    expect(sameIn('$loop, {"name": "b", "group": "pop", "steps": ["1", "6", "3"]}'), isEmpty);
    expect(sameIn('$loop, {"name": "b", "group": "pop", "steps": ["6m", "3*", "1"]}'), isEmpty);
  });

  test('all entries with one name are in the same groups, and every group has some', () {
    final known = KnownProgressions.parse(
      File(KnownProgressions.assetPath).readAsStringSync(),
    ).progressions;
    final groups = {for (final progression in known) progression.name: progression.group};
    final alsoIn = {for (final progression in known) progression.name: progression.alsoIn};
    for (final progression in known) {
      expect(progression.group, groups[progression.name], reason: progression.name);
      expect(progression.alsoIn, alsoIn[progression.name], reason: progression.name);
    }
    expect(groups.values.toSet(), ProgressionGroup.values.toSet());
  });

  test('every name has a source in the README', () {
    final readme = File('assets/config/README.md').readAsStringSync();
    final known = KnownProgressions.parse(
      File(KnownProgressions.assetPath).readAsStringSync(),
    ).progressions;
    for (final name in known.map((progression) => progression.name).toSet()) {
      expect(readme, matches(RegExp('\\| `$name` \\|.*\\]\\(https://')), reason: name);
    }
  });

  test('an entry has a usual name or only an id, never both', () {
    final result = KnownProgressions.parse('''
{"version": 1, "progressions": [
  {"name": "axis", "group": "pop", "steps": ["1", "5", "6m", "4"]},
  {"id": "loop-1-5-4", "group": "pop", "steps": ["1", "5", "4"]},
  {"name": "axis", "id": "loop-1-5-6m", "group": "pop", "steps": ["1", "5", "6m"]},
  {"id": "", "group": "pop", "steps": ["1", "5", "6m"]}
]}''');
    expect(
      [for (final known in result.progressions) (known.name, known.hasUsualName)],
      [('axis', true), ('loop-1-5-4', false)],
    );
    expect(result.problems, hasLength(2));
  });

  test('further groups are known ones, each once, and only for a progression with a name', () {
    KnownProgression? read(String keys) => KnownProgressions.parse(
      '{"version": 1, "progressions": [{$keys, "steps": ["1", "4", "5"]}]}',
    ).progressions.firstOrNull;
    const jazz = '"name": "x", "group": "jazz"';
    expect(read(jazz)!.alsoIn, isEmpty);
    expect(read('$jazz, "alsoIn": ["cityPop", "pop"]')!.alsoIn, {
      ProgressionGroup.pop,
      ProgressionGroup.cityPop,
    });
    for (final wrong in ['["polka"]', '["jazz"]', '["pop", "pop"]', '"pop"', '[3]']) {
      expect(read('$jazz, "alsoIn": $wrong'), isNull, reason: wrong);
    }
    expect(read('"id": "loop-1", "group": "pop"'), isNotNull);
    expect(read('"id": "loop-1", "group": "jazz"'), isNull);
    expect(read('"id": "loop-1", "group": "pop", "alsoIn": ["jazz"]'), isNull);
  });

  test('reads major, minor, either and flat steps', () {
    final known = KnownProgressions.parse(
      '{"version": 1, "progressions": [{"name": "x", "group": "jazz", "steps": ["1", "6m", "3*", "b7"]}]}',
    ).progressions.single;
    expect(known.group, ProgressionGroup.jazz);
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
  {"name": "good", "group": "pop", "steps": ["1", "4", "5"]},
  {"name": "", "group": "pop", "steps": ["1", "4", "5"]},
  {"name": "step", "group": "pop", "steps": ["1", "4", "8"]},
  {"name": "short", "group": "pop", "steps": ["1", "4"]},
  {"name": "group", "group": "polka", "steps": ["1", "4", "5"]},
  {"name": "no group", "steps": ["1", "4", "5"]},
  {"name": "bars", "group": "pop", "steps": ["1", "4", "5"], "bars": [1, 2]},
  7
]}''');
    expect(result.progressions.single.name, 'good');
    expect(result.problems, hasLength(7));
  });
}
