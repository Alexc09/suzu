import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';

/// Android's start screen (res/values/start_screen_colors.xml) must be the colour of the app's
/// first page in each theme, or the screen changes colour when the app has started.
void main() {
  final colours = {
    for (final match in RegExp(r'<color name="(start_screen_\w+)">#([0-9A-F]{6})</color>')
        .allMatches(File('android/app/src/main/res/values/start_screen_colors.xml').readAsStringSync()))
      match.group(1)!: int.parse('FF${match.group(2)}', radix: 16),
  };

  int pageColour(AppThemeChoice theme, Brightness brightness) =>
      buildAppTheme(theme, brightness).scaffoldBackgroundColor.toARGB32();

  final expected = {
    'start_screen_light': (AppThemeChoice.light, Brightness.light),
    'start_screen_dark': (AppThemeChoice.dark, Brightness.dark),
    'start_screen_black': (AppThemeChoice.amoledBlack, Brightness.dark),
    'start_screen_candy': (AppThemeChoice.candy, Brightness.light),
    'start_screen_sky': (AppThemeChoice.sky, Brightness.light),
    'start_screen_cloud': (AppThemeChoice.cloud, Brightness.light),
    'start_screen_fox': (AppThemeChoice.fox, Brightness.light),
  };

  test('every start screen colour is its theme\'s page colour', () {
    expect(colours.keys, unorderedEquals(expected.keys));
    for (final MapEntry(key: name, value: (theme, brightness)) in expected.entries) {
      expect(colours[name], pageColour(theme, brightness), reason: name);
    }
  });

  test('Follow system uses the Light and Dark page colours', () {
    expect(pageColour(AppThemeChoice.system, Brightness.light), colours['start_screen_light']);
    expect(pageColour(AppThemeChoice.system, Brightness.dark), colours['start_screen_dark']);
  });

  test('the themes Kotlin maps all exist (StartScreenStyles.kt)', () {
    final kotlin = File(
      'android/app/src/main/kotlin/dev/musicplayer/music_player/system/StartScreenStyles.kt',
    ).readAsStringSync();
    for (final theme in AppThemeChoice.values) {
      expect(kotlin, contains('"${theme.name}" ->'), reason: theme.name);
    }
  });
}
