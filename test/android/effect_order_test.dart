import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The effects go from Kotlin to C++ by their place in a list, and most of them are plain numbers: two swapped ones
/// compile, and then one effect gets the other's amount. So every list on the way must have the same order.
void main() {
  final kotlin = File(
    'android/app/src/main/kotlin/dev/musicplayer/music_player/sound/EffectsEngine.kt',
  ).readAsStringSync();
  final glue = File('android/app/src/main/cpp/effects/effects_jni.cpp').readAsStringSync();
  final engine = File('android/app/src/main/cpp/effects/effects_engine.h').readAsStringSync();
  final settings = File('android/app/src/main/cpp/effects/effect_settings.h').readAsStringSync();

  /// What stands between [start] and the next [end], without comments.
  String between(String code, String start, String end) {
    final from = code.indexOf(start);
    expect(from, isNonNegative, reason: '"$start" is not in the code any more');
    final to = code.indexOf(end, from + start.length);
    expect(to, isNonNegative, reason: '"$end" does not follow "$start"');
    return code
        .substring(from + start.length, to)
        .replaceAll(RegExp(r'/\*.*?\*/', dotAll: true), '')
        .replaceAll(RegExp('//.*'), '');
  }

  List<String> parts(String list) => [
    for (final part in list.split(','))
      if (part.trim().isNotEmpty) part.trim(),
  ];

  /// The names in "name: Type" (Kotlin).
  List<String> kotlinNames(String list) => [
    for (final part in parts(list)) part.split(':').first.replaceFirst('val ', '').trim(),
  ];

  /// The names in "type name" (C++).
  List<String> cppNames(String list) => [
    for (final part in parts(list)) part.split(RegExp(r'\s+')).last,
  ];

  test('each effect arrives in C++ at the place it left Kotlin from', () {
    // What Kotlin sends, against the fields it has: a new effect that is not sent shows here too.
    final fields = kotlinNames(between(kotlin, 'data class EffectTargets(', '\n) {'));
    final sent = parts(between(kotlin, 'with(targets) {\n        setTargets(', '\n        )'));
    expect(sent, [
      'handle',
      for (final field in fields)
        switch (field) {
          'room' => 'roomNumber(room)',
          'settings' => 'settings.values',
          _ => field,
        },
    ]);
    expect(kotlinNames(between(kotlin, 'private external fun setTargets(', '\n    )')), [
      'handle',
      ...fields,
    ]);

    final received = cppNames(
      between(glue, 'NATIVE_EFFECTS(setTargets)(JNIEnv* env, jobject,', ') {'),
    );
    expect(received, ['handle', ...fields]);
    final handedOn = parts(
      between(glue, '.SetTargets({', '});').replaceAll('SettingsOf(env, settings)', 'settings'),
    );
    expect(handedOn, fields);

    final struct = between(engine, 'struct EffectTargets {', 'bool IsAnyOn()');
    final cppFields = [
      for (final line in struct.split(';'))
        if (line.trim().isNotEmpty)
          for (final (i, part) in parts(line).indexed)
            i == 0
                ? RegExp(r'^\w+ (\w+) =').firstMatch(part)!.group(1)!
                : RegExp(r'^(\w+) =').firstMatch(part)!.group(1)!,
    ];
    expect(cppFields, fields);
  });

  test('each setting of an effect has the same place in Kotlin and C++', () {
    final kotlinSettings = [
      for (final match in RegExp(
        r'\("(\w+)"\)',
      ).allMatches(between(kotlin, 'enum class EngineSetting(val key: String) {', ';')))
        match.group(1)!,
    ];
    final cppSettings = parts(between(settings, 'enum Setting {', '};'));
    expect(cppSettings.last, 'kSettingCount');
    expect(
      [
        for (final name in cppSettings.take(cppSettings.length - 1))
          name.substring(1).toLowerCase(),
      ],
      [for (final key in kotlinSettings) key.toLowerCase()],
    );
  });
}
