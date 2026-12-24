import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The licences About can name. The shown words are in the ARB file.
enum CreditLicence {
  mit('mit'),
  apache2('apache-2.0'),
  bsd3('bsd-3-clause'),
  publicDomain('public-domain'),
  agpl3('agpl-3.0'),
  bsd2('bsd-2-clause'),
  mpl2('mpl-2.0'),
  lgpl20('lgpl-2.0'),
  lgpl21('lgpl-2.1'),
  isc('isc');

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
    this.licenceFile,
  });

  final String name;
  final CreditLicence licence;

  /// The pubspec.yaml dependencies this row covers.
  final List<String> flutterPackages;

  /// The build.gradle.kts `group:artifact`s this row covers.
  final List<String> androidLibraries;

  /// The native (C/C++) libraries this row covers: `FetchContent_Declare` names and
  /// `add_subdirectory` folders in android/app/src/main/cpp/CMakeLists.txt.
  final List<String> nativeLibraries;

  /// The asset holding the library's licence text, shown on About › "All open-source licences".
  /// Needed for libraries whose licence asks for its notice to ship with the app and that Flutter
  /// does not list by itself (native code).
  final String? licenceFile;
}

/// The libraries from `assets/config/credits.json` (README next to it).
abstract final class Credits {
  static const String assetPath = 'assets/config/credits.json';
  static const int formatVersion = 1;

  /// Parses [jsonText]. Never throws: a broken file gives no rows, a bad entry is skipped, and
  /// each problem is listed.
  static ({List<LibraryCredit> libraries, List<String> problems}) parse(String jsonText) {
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
          licenceFile: entry['licenceFile'] as String?,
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
    for (final key in ['flutterPackages', 'androidLibraries', 'nativeLibraries']) {
      if (raw.containsKey(key) && _strings(raw[key]) == null) {
        return '$key is not a list of strings';
      }
    }
    final licenceFile = raw['licenceFile'];
    if (raw.containsKey('licenceFile') && (licenceFile is! String || licenceFile.trim().isEmpty)) {
      return 'licenceFile is not a non-empty string';
    }
    return null;
  }

  static CreditLicence? _licenceOf(Object? id) =>
      CreditLicence.values.where((licence) => licence.id == id).firstOrNull;

  static List<String>? _strings(Object? raw) =>
      raw is List<Object?> && raw.every((item) => item is String) ? raw.cast<String>() : null;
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

/// A bundled font and its licence text (assets/fonts/LICENSES.md).
@immutable
class FontLicence {
  const FontLicence({required this.family, required this.name, required this.licenceFile});

  /// The family name under `flutter: fonts:` in pubspec.yaml.
  final String family;

  /// The name shown on the licence page.
  final String name;

  /// The asset holding the licence text, listed under `flutter: assets:` in pubspec.yaml.
  final String licenceFile;
}

/// Every font the app bundles, for About › "All open-source licences". The OFL and Apache
/// licences both ask for their text to ship with the font.
const fontLicences = [
  FontLicence(family: 'Figtree', name: 'Figtree font', licenceFile: 'assets/fonts/OFL-Figtree.txt'),
  FontLicence(
    family: 'RobotoFlex',
    name: 'Roboto Flex font',
    licenceFile: 'assets/fonts/OFL-RobotoFlex.txt',
  ),
  FontLicence(
    family: 'MaterialSymbolsRounded',
    name: 'Material Symbols Rounded icons',
    licenceFile: 'assets/fonts/LICENSE-MaterialSymbols.txt',
  ),
];

/// The licence texts of the libraries with a `licenceFile` and of the bundled fonts, for
/// Flutter's licence page (registered with `LicenseRegistry` at app start). A text that can't be
/// read is left out.
Stream<LicenseEntry> libraryLicenceEntries(AssetBundle bundle) async* {
  final texts = [
    for (final library in await loadLibraryCredits(bundle))
      if (library.licenceFile case final file?) (library.name, file),
    for (final font in fontLicences) (font.name, font.licenceFile),
  ];
  for (final (name, licenceFile) in texts) {
    try {
      final text = await bundle.loadString(licenceFile, cache: false);
      yield LicenseEntryWithLineBreaks([name], text);
    } on FlutterError catch (error) {
      // The asset is missing from the build: the other licences still show.
      debugPrint('$licenceFile: ${error.message}');
    }
  }
}

/// The library credits, read when About first opens. Tests override it.
final libraryCreditsProvider = FutureProvider<List<LibraryCredit>>(
  (ref) => loadLibraryCredits(rootBundle),
);
