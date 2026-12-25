import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// A hand-written file over the limit usually does several jobs. Generated files don't count.
///
/// [_SizeRule.oversized] holds the files that were over the limit when this check was added, with
/// their number of lines on that day. Such a file may shrink, never grow, and its entry goes once
/// the file is within the limit. Never add a file or raise a number: split the file instead.
class _SizeRule {
  const _SizeRule({
    required this.folder,
    required this.extension,
    required this.maxLines,
    required this.oversized,
  });

  final String folder;
  final String extension;
  final int maxLines;

  /// Path from the project root → lines.
  final Map<String, int> oversized;
}

const _dart = _SizeRule(
  folder: 'lib',
  extension: '.dart',
  maxLines: 600,
  oversized: {
    'lib/app/feature_tour/tour_pictures.dart': 766,
    'lib/core/widgets/mini_player.dart': 607,
    'lib/data/config/tuning.dart': 645,
    'lib/features/now_playing/chords/big_chord_view.dart': 611,
    'lib/features/player_bar/player_controller.dart': 738,
    'lib/features/search/search_view_model.dart': 603,
    'lib/features/sound/sound_controls.dart': 634,
    'lib/platform/fake_player_service.dart': 655,
  },
);

const _kotlinFolder = 'android/app/src/main/kotlin/dev/musicplayer/music_player';
const _kotlin = _SizeRule(
  folder: _kotlinFolder,
  extension: '.kt',
  maxLines: 480,
  oversized: {'$_kotlinFolder/playback/PlaybackService.kt': 778},
);

/// Pigeon and drift write `*.g.*`, `flutter gen-l10n` writes `app_localizations*.dart`.
bool _isGenerated(String path) =>
    p.posix.basenameWithoutExtension(path).endsWith('.g') ||
    path.startsWith('lib/core/l10n/app_localizations');

/// Lines of every hand-written file the rule covers, by path from the project root.
Map<String, int> _lineCounts(_SizeRule rule) {
  final counts = <String, int>{};
  for (final entity in Directory(rule.folder).listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith(rule.extension)) continue;
    final path = p.posix.joinAll(p.split(entity.path));
    if (!_isGenerated(path)) counts[path] = entity.readAsLinesSync().length;
  }
  return counts;
}

/// What is wrong with [lineCounts], each with what to do about it.
List<String> _sizeProblems(_SizeRule rule, Map<String, int> lineCounts) {
  final problems = <String>[];
  for (final MapEntry(key: path, value: lines) in lineCounts.entries) {
    final listed = rule.oversized[path];
    if (lines <= rule.maxLines) {
      if (listed != null) {
        problems.add(
          '$path has $lines lines, within the limit of ${rule.maxLines}. Good: now delete its '
          'entry from the list in test/file_size_test.dart, so that it stays small.',
        );
      }
    } else if (listed == null) {
      problems.add(
        '$path has $lines lines; the limit is ${rule.maxLines}. Move one of its jobs into a file '
        'of its own. Do not add the file to the list in test/file_size_test.dart.',
      );
    } else if (lines > listed) {
      problems.add(
        '$path has $lines lines and may have at most $listed: it was already too long, so it may '
        'only shrink. Put the new code in a file of its own, or move one of its jobs out. Do not '
        'raise the number in test/file_size_test.dart.',
      );
    }
  }
  for (final path in rule.oversized.keys) {
    if (!lineCounts.containsKey(path)) {
      problems.add(
        '$path is gone. Delete its entry from the list in test/file_size_test.dart. If the file '
        'was renamed and is still too long, give the entry the new path and keep the number.',
      );
    }
  }
  return problems;
}

void main() {
  for (final rule in [_dart, _kotlin]) {
    test('no hand-written ${rule.extension} file is over ${rule.maxLines} lines', () {
      final lineCounts = _lineCounts(rule);
      expect(
        lineCounts,
        isNotEmpty,
        reason: 'no files found in ${rule.folder}; is the working directory the project root?',
      );
      final problems = _sizeProblems(rule, lineCounts);
      expect(problems, isEmpty, reason: problems.join('\n'));
    });
  }

  group('the check itself', () {
    const rule = _SizeRule(
      folder: 'lib',
      extension: '.dart',
      maxLines: 600,
      oversized: {'lib/old.dart': 700},
    );

    test('a file at the limit and a listed file that did not grow are fine', () {
      expect(_sizeProblems(rule, {'lib/a.dart': 600, 'lib/old.dart': 700}), isEmpty);
      expect(_sizeProblems(rule, {'lib/old.dart': 601}), isEmpty);
    });

    test('a new file over the limit is reported', () {
      expect(_sizeProblems(rule, {'lib/a.dart': 601, 'lib/old.dart': 700}), [
        contains('lib/a.dart has 601 lines; the limit is 600. Move one of its jobs'),
      ]);
    });

    test('a listed file that grew is reported', () {
      expect(_sizeProblems(rule, {'lib/old.dart': 701}), [contains('may have at most 700')]);
    });

    test('an entry that is no longer needed is reported', () {
      expect(_sizeProblems(rule, {'lib/old.dart': 600}), [contains('now delete its entry')]);
      expect(_sizeProblems(rule, {}), [contains('lib/old.dart is gone')]);
    });

    test('generated files do not count', () {
      expect(_isGenerated('lib/platform/bridge/bridge.g.dart'), isTrue);
      expect(_isGenerated('$_kotlinFolder/bridge/Bridge.g.kt'), isTrue);
      expect(_isGenerated('lib/core/l10n/app_localizations_de.dart'), isTrue);
      expect(_isGenerated('lib/core/l10n/genre_name.dart'), isFalse);
    });
  });
}
