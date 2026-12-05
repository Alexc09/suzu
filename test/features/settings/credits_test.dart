import 'dart:io';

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

/// The `FetchContent_Declare` names in the native build (whisper.cpp, later Essentia).
List<String> _nativeLibraries() => [
  for (final match in RegExp(r'FetchContent_Declare\(\s*(\w+)').allMatches(
    File('android/app/src/main/cpp/CMakeLists.txt').readAsStringSync(),
  ))
    match.group(1)!,
];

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
      expect(
        libraries,
        contains('com.microsoft.onnxruntime:onnxruntime-android'),
      );
      expect(libraries.where((name) => !covered.contains(name)), isEmpty);
    });

    test('names every native library the app builds', () {
      final covered = {for (final l in result.libraries) ...l.nativeLibraries};
      final libraries = _nativeLibraries();
      expect(libraries, contains('whisper_cpp'));
      expect(libraries.where((name) => !covered.contains(name)), isEmpty);
    });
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
    expect(
      Credits.parse('{"version": 2, "libraries": []}').problems,
      isNotEmpty,
    );
  });
}
