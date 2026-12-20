import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_palette.dart';

/// Android's widget picker shows the widgets in the app's default Light colours, from a file of its
/// own: the app does not run then.
void main() {
  test('the widget picker has the colours of the default Light theme', () {
    final file = File('android/app/src/main/res/values/widget_preview_colors.xml');
    final shown = {
      for (final match in RegExp(
        r'name="widget_preview_(\w+)">#(\w{8})<',
      ).allMatches(file.readAsStringSync()))
        match[1]!: match[2],
    };
    final palette = TonalPalette.light();
    String hex(Color color) => color.toARGB32().toRadixString(16).toUpperCase();
    expect(shown, {
      'card': hex(palette.surfaceContainer),
      'title': hex(palette.onSurface),
      'artist': hex(palette.onSurfaceVariant),
      'play': hex(palette.primary),
      'on_play': hex(palette.onPrimary),
      'tile': hex(palette.secondaryContainer),
      'on_tile': hex(palette.onSecondaryContainer),
      'track': hex(palette.surfaceContainerHigh),
    });
  });
}
