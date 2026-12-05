import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/library_scan/not_music_folder_hints.dart';

/// An asset bundle without any files.
class _EmptyBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) =>
      throw FlutterError('Unable to load asset: "$key".');
}

void main() {
  group('content of assets/config/not_music_folders.json', () {
    final result = NotMusicFolderHints.parse(
      File(NotMusicFolderHints.assetPath).readAsStringSync(),
    );

    test('has no problems', () {
      expect(result.problems, isEmpty);
      expect(result.hints.patterns, isNotEmpty);
    });

    test('catches the usual non-music folders, any case', () {
      final hints = result.hints;
      expect(hints.matchIn('Music/Audiobooks/'), 'audiobooks');
      expect(hints.matchIn('Music/Audio Book Club/'), 'audio book');
      expect(hints.matchIn('Podcasts/'), 'podcasts');
      expect(hints.matchIn('Ringtones/'), 'ringtones');
      expect(hints.matchIn('Notifications/'), 'notifications');
      expect(hints.matchIn('Alarms/'), 'alarms');
      expect(hints.matchIn('Recordings/'), 'recordings');
      expect(hints.matchIn('Music/Voice Notes/'), 'voice notes');
      expect(hints.matchIn('Music/Hörbücher/'), 'hörbücher');
    });

    test('leaves music folders alone', () {
      final hints = result.hints;
      expect(hints.matchIn('Music/'), isNull);
      expect(hints.matchIn('Music/Made-up Band/Live/'), isNull);
      expect(hints.matchIn('Download/'), isNull);
    });
  });

  group('parse never throws', () {
    test('broken JSON gives no hints', () {
      final result = NotMusicFolderHints.parse('{');
      expect(result.hints.patterns, isEmpty);
      expect(result.problems, hasLength(1));
    });

    test('another version gives no hints', () {
      final result = NotMusicFolderHints.parse(
        '{"version": 2, "folderNamePatterns": ["podcasts?"]}',
      );
      expect(result.hints.patterns, isEmpty);
      expect(result.problems.single, contains('version'));
    });

    test('a bad pattern is skipped, the rest still work', () {
      final result = NotMusicFolderHints.parse(
        '{"version": 1, "folderNamePatterns": ["(", 3, "podcasts?"]}',
      );
      expect(result.problems, hasLength(2));
      expect(result.hints.matchIn('Podcasts/'), 'podcasts');
    });
  });

  test('a missing file gives no hints instead of an error', () async {
    final hints = await loadNotMusicFolderHints(_EmptyBundle());
    expect(hints.patterns, isEmpty);
  });
}
