import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Folder names that look like audiobooks, podcasts, ringtones or voice notes, read from
/// `assets/config/not_music_folders.json` (README next to it). On the first start these folders
/// start unticked in "Pick music folders" (design item 17).
@immutable
class NotMusicFolderHints {
  const NotMusicFolderHints(this.patterns);

  /// No hints: every folder starts ticked. The fallback for a missing or broken file.
  static const NotMusicFolderHints none = NotMusicFolderHints([]);

  static const String assetPath = 'assets/config/not_music_folders.json';

  /// The format version this code reads.
  static const int formatVersion = 1;

  final List<RegExp> patterns;

  /// The part of [relativePath] that looks like a non-music folder, lower-cased
  /// ("Music/Ringtones/" → "ringtones"), or null when it looks like music.
  String? matchIn(String relativePath) {
    for (final pattern in patterns) {
      final match = pattern.firstMatch(relativePath);
      if (match != null) return match.group(0)!.toLowerCase();
    }
    return null;
  }

  /// Parses [jsonText]. Never throws: a broken file gives [none], a bad pattern is skipped, and
  /// each problem is listed.
  static ({NotMusicFolderHints hints, List<String> problems}) parse(
    String jsonText,
  ) {
    Object? decoded;
    try {
      decoded = jsonDecode(jsonText);
    } on FormatException catch (e) {
      return (hints: none, problems: ['not valid JSON: ${e.message}']);
    }
    if (decoded is! Map<String, Object?>) {
      return (hints: none, problems: ['top level is not an object']);
    }
    if (decoded['version'] != formatVersion) {
      return (
        hints: none,
        problems: ['version ${decoded['version']} is not $formatVersion'],
      );
    }
    final rawPatterns = decoded['folderNamePatterns'];
    if (rawPatterns is! List<Object?>) {
      return (hints: none, problems: ['folderNamePatterns is not a list']);
    }
    final problems = <String>[];
    final patterns = <RegExp>[];
    for (final (index, raw) in rawPatterns.indexed) {
      if (raw is! String || raw.trim().isEmpty) {
        problems.add('folderNamePatterns[$index] is not a non-empty string');
        continue;
      }
      try {
        patterns.add(RegExp(raw, caseSensitive: false, unicode: true));
      } on FormatException catch (e) {
        problems.add('folderNamePatterns[$index] "$raw": ${e.message}');
      }
    }
    return (hints: NotMusicFolderHints(patterns), problems: problems);
  }
}

/// Reads the hints file from [bundle]. A missing file gives [NotMusicFolderHints.none], so the
/// picker still works (every folder starts ticked).
Future<NotMusicFolderHints> loadNotMusicFolderHints(AssetBundle bundle) async {
  try {
    final text = await bundle.loadString(NotMusicFolderHints.assetPath);
    final result = NotMusicFolderHints.parse(text);
    for (final problem in result.problems) {
      debugPrint('${NotMusicFolderHints.assetPath}: $problem');
    }
    return result.hints;
  } on FlutterError catch (error) {
    // The asset is missing from the build: fall back to no hints instead of failing onboarding.
    debugPrint('${NotMusicFolderHints.assetPath}: ${error.message}');
    return NotMusicFolderHints.none;
  }
}

/// The hints. lib/app reads the file before the first frame and overrides this; the default
/// reads it on first use (tests).
final notMusicFolderHintsProvider = FutureProvider<NotMusicFolderHints>(
  (ref) => loadNotMusicFolderHints(rootBundle),
);
