import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One version's entry on Settings › What's new.
@immutable
class WhatsNewRelease {
  const WhatsNewRelease({required this.version, required this.changes});

  /// As shown, such as "1.0".
  final String version;

  /// Each change's text by language code ("en", "de"…). Every change has "en".
  final List<Map<String, String>> changes;

  /// The changes in [languageCode], each falling back to English when it has no translation.
  List<String> changesIn(String languageCode) => [
    for (final texts in changes) texts[languageCode] ?? texts[WhatsNew.fallbackLanguage]!,
  ];
}

/// The release notes from `assets/config/whats_new.json` (README next to it), newest first.
abstract final class WhatsNew {
  static const String assetPath = 'assets/config/whats_new.json';
  static const int formatVersion = 1;
  static const String fallbackLanguage = 'en';

  /// Parses [jsonText]. Never throws: a broken file gives no releases, a bad release or change
  /// is skipped, and each problem is listed.
  static ({List<WhatsNewRelease> releases, List<String> problems}) parse(String jsonText) {
    Object? decoded;
    try {
      decoded = jsonDecode(jsonText);
    } on FormatException catch (e) {
      return (releases: const [], problems: ['not valid JSON: ${e.message}']);
    }
    if (decoded is! Map<String, Object?>) {
      return (releases: const [], problems: ['top level is not an object']);
    }
    if (decoded['version'] != formatVersion) {
      return (releases: const [], problems: ['version ${decoded['version']} is not $formatVersion']);
    }
    final rawReleases = decoded['releases'];
    if (rawReleases is! List<Object?>) {
      return (releases: const [], problems: ['releases is not a list']);
    }
    final problems = <String>[];
    final releases = <WhatsNewRelease>[];
    for (final (index, raw) in rawReleases.indexed) {
      final where = 'releases[$index]';
      if (raw is! Map<String, Object?>) {
        problems.add('$where: not an object');
        continue;
      }
      final version = raw['version'];
      final rawChanges = raw['changes'];
      if (version is! String || version.trim().isEmpty) {
        problems.add('$where: version is not a non-empty string');
        continue;
      }
      if (rawChanges is! List<Object?>) {
        problems.add('$where: changes is not a list');
        continue;
      }
      final changes = <Map<String, String>>[];
      for (final (changeIndex, change) in rawChanges.indexed) {
        final texts = _textsOf(change);
        if (texts == null) {
          problems.add(
            '$where.changes[$changeIndex]: not an object of non-empty texts with "$fallbackLanguage"',
          );
          continue;
        }
        changes.add(texts);
      }
      if (changes.isEmpty) {
        problems.add('$where: no changes');
        continue;
      }
      releases.add(WhatsNewRelease(version: version, changes: changes));
    }
    return (releases: releases, problems: problems);
  }

  static Map<String, String>? _textsOf(Object? raw) {
    if (raw is! Map<String, Object?>) return null;
    final texts = <String, String>{};
    for (final MapEntry(:key, :value) in raw.entries) {
      if (value is! String || value.trim().isEmpty) return null;
      texts[key] = value;
    }
    return texts.containsKey(fallbackLanguage) ? texts : null;
  }
}

/// Reads the release notes from [bundle]. A missing file gives no releases.
Future<List<WhatsNewRelease>> loadWhatsNew(AssetBundle bundle) async {
  try {
    final result = WhatsNew.parse(await bundle.loadString(WhatsNew.assetPath));
    for (final problem in result.problems) {
      debugPrint('${WhatsNew.assetPath}: $problem');
    }
    return result.releases;
  } on FlutterError catch (error) {
    // The asset is missing from the build: What's new shows its empty state.
    debugPrint('${WhatsNew.assetPath}: ${error.message}');
    return const [];
  }
}

/// The release notes, read when Settings first shows. Tests override it.
final whatsNewProvider = FutureProvider<List<WhatsNewRelease>>(
  (ref) => loadWhatsNew(rootBundle),
);
