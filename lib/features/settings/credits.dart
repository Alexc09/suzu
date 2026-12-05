import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The licences About can name. The shown words are in the ARB file.
enum CreditLicence {
  mit('mit'),
  apache2('apache-2.0'),
  bsd3('bsd-3-clause'),
  publicDomain('public-domain');

  const CreditLicence(this.id);

  /// The id used in credits.json.
  final String id;
}

/// One library row in About › Libraries.
@immutable
class LibraryCredit {
  const LibraryCredit({
    required this.name,
    required this.licence,
    this.flutterPackages = const [],
    this.androidLibraries = const [],
    this.nativeLibraries = const [],
  });

  final String name;
  final CreditLicence licence;

  /// The pubspec.yaml dependencies this row covers.
  final List<String> flutterPackages;

  /// The build.gradle.kts `group:artifact`s this row covers.
  final List<String> androidLibraries;

  /// The native (C/C++) libraries this row covers: `FetchContent_Declare` names in
  /// android/app/src/main/cpp/CMakeLists.txt.
  final List<String> nativeLibraries;
}

/// The libraries from `assets/config/credits.json` (README next to it).
abstract final class Credits {
  static const String assetPath = 'assets/config/credits.json';
  static const int formatVersion = 1;

  /// Parses [jsonText]. Never throws: a broken file gives no rows, a bad entry is skipped, and
  /// each problem is listed.
  static ({List<LibraryCredit> libraries, List<String> problems}) parse(
    String jsonText,
  ) {
    Object? decoded;
    try {
      decoded = jsonDecode(jsonText);
    } on FormatException catch (e) {
      return (libraries: const [], problems: ['not valid JSON: ${e.message}']);
    }
    if (decoded is! Map<String, Object?>) {
      return (libraries: const [], problems: ['top level is not an object']);
    }
    if (decoded['version'] != formatVersion) {
      return (
        libraries: const [],
        problems: ['version ${decoded['version']} is not $formatVersion'],
      );
    }
    final rawLibraries = decoded['libraries'];
    if (rawLibraries is! List<Object?>) {
      return (libraries: const [], problems: ['libraries is not a list']);
    }
    final problems = <String>[];
    final libraries = <LibraryCredit>[];
    for (final (index, raw) in rawLibraries.indexed) {
      final problem = _problemOf(raw);
      if (problem != null) {
        problems.add('libraries[$index]: $problem');
        continue;
      }
      final entry = raw! as Map<String, Object?>;
      libraries.add(
        LibraryCredit(
          name: entry['name']! as String,
          licence: _licenceOf(entry['licence'])!,
          flutterPackages: _strings(entry['flutterPackages']) ?? const [],
          androidLibraries: _strings(entry['androidLibraries']) ?? const [],
          nativeLibraries: _strings(entry['nativeLibraries']) ?? const [],
        ),
      );
    }
    return (libraries: libraries, problems: problems);
  }

  static String? _problemOf(Object? raw) {
    if (raw is! Map<String, Object?>) return 'not an object';
    final name = raw['name'];
    if (name is! String || name.trim().isEmpty) {
      return 'name is not a non-empty string';
    }
    if (_licenceOf(raw['licence']) == null) {
      return 'unknown licence "${raw['licence']}"';
    }
    for (final key in [
      'flutterPackages',
      'androidLibraries',
      'nativeLibraries',
    ]) {
      if (raw.containsKey(key) && _strings(raw[key]) == null) {
        return '$key is not a list of strings';
      }
    }
    return null;
  }

  static CreditLicence? _licenceOf(Object? id) =>
      CreditLicence.values.where((licence) => licence.id == id).firstOrNull;

  static List<String>? _strings(Object? raw) =>
      raw is List<Object?> && raw.every((item) => item is String)
      ? raw.cast<String>()
      : null;
}

/// Reads the credits from [bundle]. A missing file gives no library rows.
Future<List<LibraryCredit>> loadLibraryCredits(AssetBundle bundle) async {
  try {
    final result = Credits.parse(await bundle.loadString(Credits.assetPath));
    for (final problem in result.problems) {
      debugPrint('${Credits.assetPath}: $problem');
    }
    return result.libraries;
  } on FlutterError catch (error) {
    // The asset is missing from the build: About still shows the model credits.
    debugPrint('${Credits.assetPath}: ${error.message}');
    return const [];
  }
}

/// The library credits, read when About first opens. Tests override it.
final libraryCreditsProvider = FutureProvider<List<LibraryCredit>>(
  (ref) => loadLibraryCredits(rootBundle),
);
