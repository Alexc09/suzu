import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';

void main() {
  final text = File(Tuning.assetPath).readAsStringSync();

  test('tuning.json\'s sound block reads with no problems and matches the design', () {
    final result = Tuning.parse(text);
    expect(result.problems.where((p) => p.startsWith('sound.')), isEmpty);
    final sound = result.tuning.sound;
    expect(sound.presets.map((p) => p.id), SoundTuning.presetIds);
    expect(sound.presetById('vocal')!.points, [
      (frequencyHz: 200.0, gainDb: -2.0, q: 0.9),
      (frequencyHz: 1800.0, gainDb: 2.5, q: 1.0),
      (frequencyHz: 4000.0, gainDb: 3.0, q: 1.2),
    ]);
    expect(sound.presetById('flat')!.points, isEmpty);
    expect((sound.gainLimitDb, sound.gainStepDb, sound.snapToZeroWithinDb), (12.0, 0.5, 0.5));
    expect((sound.preampMinDb, sound.preampMaxDb), (-15.0, 6.0));
    expect((sound.maxPoints, sound.minQ, sound.maxQ, sound.newPointQ), (10, 0.3, 10.0, 1.4));
    expect(sound.loudnessTargetsLufs, [-18.0, -14.0, -11.0]);
    expect(sound.autoEqResultLimit, 50);
  });

  test('the file\'s values are the built-in defaults', () {
    final fromFile = Tuning.parse(text).tuning.sound;
    const defaults = SoundTuning();
    expect(fromFile.autoEqPopularIds, defaults.autoEqPopularIds);
    expect(fromFile.loudnessTargetsLufs, defaults.loudnessTargetsLufs);
    for (final preset in defaults.presets) {
      expect(fromFile.presetById(preset.id)!.points, preset.points, reason: preset.id);
    }
  });

  Map<String, Object?> withSound(Map<String, Object?> sound) {
    final json = jsonDecode(text) as Map<String, Object?>;
    return json..['sound'] = {...json['sound']! as Map<String, Object?>, ...sound};
  }

  test('bad presets and targets fall back to the design values', () {
    final result = Tuning.parse(
      jsonEncode(
        withSound({
          'presets': [
            {'id': 'flat', 'points': []},
            {'id': 'party', 'points': []},
          ],
          'loudnessTargetsLufs': [-11, -14, -18],
        }),
      ),
    );
    expect(result.problems, hasLength(2));
    expect(result.tuning.sound.presets.map((p) => p.id), SoundTuning.presetIds);
    expect(result.tuning.sound.loudnessTargetsLufs, [-18.0, -14.0, -11.0]);
  });

  test('a preset point outside the range falls back', () {
    final presets = [
      for (final id in SoundTuning.presetIds)
        {
          'id': id,
          'points': id == 'bass'
              ? [
                  [5, 5, 0.8],
                ]
              : [],
        },
    ];
    final result = Tuning.parse(jsonEncode(withSound({'presets': presets})));
    expect(result.problems.single, startsWith('sound.presets'));
    expect(result.tuning.sound.presetById('bass')!.points, hasLength(2));
  });
}
