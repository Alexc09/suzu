import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/lyrics/lyrics_config.dart';

void main() {
  group('assets/config/lyrics.json', () {
    test('has no problems', () {
      final result = LyricsConfig.parse(File(LyricsConfig.assetPath).readAsStringSync());
      expect(result.problems, isEmpty);
    });

    test('holds the documented values (a typo would silently fall back)', () {
      final config = LyricsConfig.parse(File(LyricsConfig.assetPath).readAsStringSync()).config;
      expect(config.lrclib.baseUrl, 'https://lrclib.net');
      expect(config.lrclib.getPath, '/api/get');
      expect(config.lrclib.searchPath, '/api/search');
      expect(config.lrclib.userAgent, isNot(contains('@')), reason: 'no personal data');
      expect(config.lrclib.minGapBetweenRequestsMs, inInclusiveRange(200, 5000));
      expect(config.karaoke.seekLeadMs, 50);
      expect(config.karaoke.followPauseMs, 3500);
      expect(config.karaoke.currentLinePosition, 0.42);
      expect(
        config.karaoke.currentLineToleranceMs,
        greaterThan(config.karaoke.seekLeadMs),
        reason: 'a tapped line must count as current while paused',
      );
    });
  });

  test('every key in the README table for lyrics.json exists in the file', () {
    final text = File(LyricsConfig.assetPath).readAsStringSync();
    final section = File('assets/config/README.md')
        .readAsStringSync()
        .split(RegExp(r'^## ', multiLine: true))
        .firstWhere((part) => part.startsWith('lyrics.json'));
    final keys = RegExp(r'^\| `([a-zA-Z.]+)` \|', multiLine: true)
        .allMatches(section)
        .map((m) => m.group(1)!)
        .toList();
    expect(keys, hasLength(greaterThan(10)));
    for (final key in keys) {
      expect(text, contains('"${key.split('.').last}"'), reason: key);
    }
  });

  group('safe fallbacks', () {
    test('broken JSON gives the defaults and says why', () {
      final result = LyricsConfig.parse('{nope');
      expect(result.config.lrclib.baseUrl, const LrclibConfig().baseUrl);
      expect(result.problems.single, startsWith('not valid JSON'));
    });

    test('another version gives the defaults', () {
      final result = LyricsConfig.parse('{"version": 2}');
      expect(result.config.karaoke.seekLeadMs, 50);
      expect(result.problems, isNotEmpty);
    });

    test('a bad value falls back alone; plain http is refused', () {
      final result = LyricsConfig.parse('''
{"version": 1,
 "lrclib": {"baseUrl": "http://lrclib.net", "minGapBetweenRequestsMs": -1, "userAgent": "x"},
 "cache": {"notFoundRememberDays": 3},
 "karaoke": {"currentLinePosition": 2},
 "gaps": {}}
''');
      expect(result.config.lrclib.baseUrl, 'https://lrclib.net');
      expect(result.config.lrclib.minGapBetweenRequestsMs, 500);
      expect(result.config.lrclib.userAgent, 'x');
      expect(result.config.cache.notFoundRememberDays, 3);
      expect(result.config.karaoke.currentLinePosition, 0.42);
      expect(result.problems.join('\n'), contains('lrclib.baseUrl'));
      expect(result.problems.join('\n'), contains('karaoke.currentLinePosition'));
    });

    test('a trailing slash on the base URL is removed', () {
      final result = LyricsConfig.parse('{"version": 1, "lrclib": {"baseUrl": "https://example.test/"}}');
      expect(result.config.lrclib.baseUrl, 'https://example.test');
    });
  });
}
