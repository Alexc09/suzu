import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/config/tuning_loader.dart';

void main() {
  group('content of assets/config/tuning.json', () {
    final text = File(Tuning.assetPath).readAsStringSync();

    test('has no problems', () {
      expect(Tuning.parse(text).problems, isEmpty);
    });

    test('matches the decided numbers', () {
      final t = Tuning.parse(text).tuning;
      expect(t.moreLikeThis.seedWeight, 0.5);
      expect(t.moreLikeThis.lastSongWeight, 0.5);
      expect(t.mixes.mixCount, 8);
      expect(t.mixes.maxExampleSeconds, 600);
      expect(t.mixes.duplicateSimilarity, 0.97);
      expect(t.mixes.lateNightStartHour, 22);
      expect(t.mixes.lateNightEndHour, 6);
      expect(t.mixes.lateNightCalmBonus, 0.1);
      expect(t.mixes.lateNightEnergeticPenalty, 0.1);
      expect(t.mixes.shownYesterdayPenalty, 0.15);
      expect(t.labels.styleMinScore, 0.1);
      expect(t.labels.languageMinConfidence, 0.7);
    });

    test('every key in the README table exists in the file', () {
      final readme = File('assets/config/README.md').readAsStringSync();
      final keys = RegExp(r'^\| `([a-zA-Z.]+)` \|', multiLine: true)
          .allMatches(readme)
          .map((m) => m.group(1)!);
      for (final key in keys) {
        expect(text, contains('"${key.split('.').last}"'), reason: key);
      }
    });
  });

  group('safe fallback', () {
    test('not JSON gives all defaults', () {
      final result = Tuning.parse('{oops');
      expect(result.problems.single, startsWith('not valid JSON'));
      expect(result.tuning.mixes.mixCount, 8);
    });

    test('a bad value falls back alone and is reported', () {
      final result = Tuning.parse('{"version": 1, '
          '"moreLikeThis": {"seedWeight": 7, "lastSongWeight": 0.3}, '
          '"mixes": {"mixCount": "eight"}, "labels": {}}');
      expect(result.tuning.moreLikeThis.seedWeight, 0.5);
      expect(result.tuning.moreLikeThis.lastSongWeight, 0.3);
      expect(result.tuning.mixes.mixCount, 8);
      expect(result.problems,
          contains(startsWith('moreLikeThis.seedWeight = 7 is not valid')));
      expect(result.problems, contains(startsWith('mixes.mixCount = eight')));
    });

    test('an unknown version uses defaults', () {
      final result = Tuning.parse('{"version": 2, "labels": {"styleMinScore": 0.5}}');
      expect(result.tuning.labels.styleMinScore, 0.1);
      expect(result.problems.single, contains('version 2'));
    });

    test('a missing asset gives defaults instead of crashing', () async {
      final tuning = await loadTuning(_EmptyBundle());
      expect(tuning.labels.styleTopGuesses, 3);
    });
  });
}

class _EmptyBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) =>
      throw FlutterError('Unable to load asset: $key');
}
