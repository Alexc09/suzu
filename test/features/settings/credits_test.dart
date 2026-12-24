import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/settings/credits.dart';

/// The runtime dependencies in pubspec.yaml (`dependencies:` only, not dev ones).
List<String> _pubspecDependencies() {
  final lines = File('pubspec.yaml').readAsLinesSync();
  final start = lines.indexOf('dependencies:');
  final names = <String>[];
  for (final line in lines.skip(start + 1)) {
    final isNextTopLevelKey = line.isNotEmpty && !line.startsWith(' ');
    if (isNextTopLevelKey) break;
    final match = RegExp(r'^  ([a-z0-9_]+):').firstMatch(line);
    if (match != null) names.add(match.group(1)!);
  }
  return names;
}

/// The `group:artifact` of every `implementation(...)` in the app's Gradle file.
List<String> _gradleLibraries() => [
  for (final match in RegExp(
    r'^\s*implementation\("([^:"]+:[^:"]+):',
    multiLine: true,
  ).allMatches(File('android/app/build.gradle.kts').readAsStringSync()))
    match.group(1)!,
];

/// The `FetchContent_Declare` names (whisper.cpp) and `add_subdirectory` folders (the Essentia
/// build) in the native build.
List<String> _nativeLibraries() => [
  for (final match in RegExp(
    r'(?:FetchContent_Declare|add_subdirectory)\(\s*(\w+)',
  ).allMatches(File('android/app/src/main/cpp/CMakeLists.txt').readAsStringSync()))
    match.group(1)!,
];

/// The `flutter: assets:` entries of pubspec.yaml.
List<String> _pubspecAssets() => [
  for (final match in RegExp(
    r'^    - (\S+)$',
    multiLine: true,
  ).allMatches(File('pubspec.yaml').readAsStringSync()))
    match.group(1)!,
];

/// The `family:` names under `flutter: fonts:` in pubspec.yaml.
List<String> _pubspecFontFamilies() => [
  for (final match in RegExp(
    r'^    - family: (\S+)$',
    multiLine: true,
  ).allMatches(File('pubspec.yaml').readAsStringSync()))
    match.group(1)!,
];

bool _isBundled(String path, List<String> assets) =>
    assets.any((asset) => asset == path || (asset.endsWith('/') && path.startsWith(asset)));

/// Licences whose notice must ship with the app (third_party LICENCES.md of the Essentia build).
const _noticeLicences = {
  CreditLicence.mit,
  CreditLicence.bsd2,
  CreditLicence.bsd3,
  CreditLicence.mpl2,
  CreditLicence.agpl3,
  CreditLicence.lgpl20,
  CreditLicence.lgpl21,
};

void main() {
  group('content of assets/config/credits.json', () {
    final result = Credits.parse(File(Credits.assetPath).readAsStringSync());

    test('has no problems', () {
      expect(result.problems, isEmpty);
      expect(result.libraries, isNotEmpty);
    });

    test('names every Flutter package the app depends on', () {
      final covered = {for (final l in result.libraries) ...l.flutterPackages};
      final dependencies = _pubspecDependencies();
      expect(dependencies, contains('drift')); // the reader found the list
      expect(dependencies.where((name) => !covered.contains(name)), isEmpty);
    });

    test('names every Android library the app depends on', () {
      final covered = {for (final l in result.libraries) ...l.androidLibraries};
      final libraries = _gradleLibraries();
      expect(libraries, contains('com.microsoft.onnxruntime:onnxruntime-android'));
      expect(libraries.where((name) => !covered.contains(name)), isEmpty);
    });

    test('names every native library the app builds', () {
      final covered = {for (final l in result.libraries) ...l.nativeLibraries};
      final libraries = _nativeLibraries();
      expect(libraries, containsAll(['whisper_cpp', 'tempokey']));
      expect(libraries.where((name) => !covered.contains(name)), isEmpty);
    });

    test('ships the licence text of native code under MIT, BSD, MPL or AGPL', () {
      final missing = [
        for (final l in result.libraries)
          if (l.nativeLibraries.isNotEmpty &&
              _noticeLicences.contains(l.licence) &&
              l.licenceFile == null)
            l.name,
      ];
      expect(missing, isEmpty);
      expect(
        [for (final l in result.libraries) l.name],
        containsAll([
          'whisper.cpp (ggml)',
          'Essentia',
          'KissFFT',
          'libsamplerate',
          'Eigen',
          'LAME',
        ]),
      );
    });

    test('every licence file exists and is bundled', () {
      final assets = _pubspecAssets();
      expect(assets, contains('assets/config/')); // the reader found the list
      for (final library in result.libraries) {
        final path = library.licenceFile;
        if (path == null) continue;
        expect(File(path).readAsStringSync().trim(), isNotEmpty, reason: path);
        expect(_isBundled(path, assets), isTrue, reason: '$path is not in pubspec.yaml');
      }
    });
  });

  test('every bundled font has a licence text that exists and is bundled', () {
    final families = _pubspecFontFamilies();
    expect(families, contains('Figtree')); // the reader found the list
    expect([for (final font in fontLicences) font.family], unorderedEquals(families));
    final assets = _pubspecAssets();
    for (final font in fontLicences) {
      final path = font.licenceFile;
      expect(File(path).readAsStringSync().trim(), isNotEmpty, reason: path);
      expect(_isBundled(path, assets), isTrue, reason: '$path is not in pubspec.yaml');
    }
  });

  test('the licence page also gets each font licence', () async {
    final bundle = _MapBundle({
      Credits.assetPath: '{"version": 1, "libraries": []}',
      for (final font in fontLicences) font.licenceFile: 'Licence of ${font.name}',
    });
    final entries = await libraryLicenceEntries(bundle).toList();
    expect(
      [for (final e in entries) e.packages.single],
      [for (final font in fontLicences) font.name],
    );
  });

  test('licence entries come from each licenceFile; a missing one is left out', () async {
    final bundle = _MapBundle({
      Credits.assetPath: '''
        {"version": 1, "libraries": [
          {"name": "Shown", "licence": "bsd-2-clause", "licenceFile": "a.txt"},
          {"name": "No text", "licence": "mit"},
          {"name": "Missing", "licence": "mpl-2.0", "licenceFile": "gone.txt"}
        ]}''',
      'a.txt': 'Copyright (c) Someone\n\nRedistribution is permitted.',
    });
    final entries = await libraryLicenceEntries(bundle).toList();
    expect(entries, hasLength(1));
    expect(entries.single.packages, ['Shown']);
    expect(
      [for (final p in entries.single.paragraphs) p.text],
      ['Copyright (c) Someone', 'Redistribution is permitted.'],
    );
  });

  test('a licenceFile that is not a non-empty string is a bad entry', () {
    final result = Credits.parse('''
      {"version": 1, "libraries": [
        {"name": "Empty", "licence": "mit", "licenceFile": " "},
        {"name": "Number", "licence": "mit", "licenceFile": 3}
      ]}''');
    expect(result.libraries, isEmpty);
    expect(result.problems, hasLength(2));
  });

  test('a bad entry is skipped and listed; good ones stay', () {
    final result = Credits.parse('''
      {"version": 1, "libraries": [
        {"name": "Good", "licence": "mit", "flutterPackages": ["good"]},
        {"name": "Bad", "licence": "gpl-9"},
        {"name": "", "licence": "mit"},
        {"name": "Wrong list", "licence": "mit", "androidLibraries": [1]}
      ]}''');
    expect([for (final l in result.libraries) l.name], ['Good']);
    expect(result.libraries.single.licence, CreditLicence.mit);
    expect(result.problems, hasLength(3));
  });

  test('a broken file or another version gives no rows', () {
    expect(Credits.parse('{').libraries, isEmpty);
    expect(Credits.parse('{"version": 2, "libraries": []}').problems, isNotEmpty);
  });
}

/// An asset bundle holding [files]; any other key is a missing asset.
class _MapBundle extends CachingAssetBundle {
  _MapBundle(this.files);

  final Map<String, String> files;

  @override
  Future<ByteData> load(String key) async {
    final text = files[key];
    if (text == null) throw FlutterError('Unable to load asset: $key');
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(text)));
  }
}
