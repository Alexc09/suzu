import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart' show Brightness;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/cover_hue_sync.dart';
import 'package:music_player/app/wiring/now_playing_extras_sync.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/core/theme/cover_hue.dart';
import 'package:music_player/core/widgets/song_cover.dart';

/// The colours the app gives songs, in a file that Kotlin's SongColoursTest reads too: Kotlin makes
/// the widgets' colours itself while the app is closed, and they must be the same. After a change of
/// a theme, write the file again with `UPDATE_WIDGET_COLOURS=1 flutter test <this file>`, then change
/// SongColours.kt until its test passes.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the file of widget colours for Kotlin is what the app shows', () async {
    final file = File('test/fixtures/widget_song_colours.json');
    final now = '${const JsonEncoder.withIndent(' ').convert(await _expected())}\n';
    if (Platform.environment['UPDATE_WIDGET_COLOURS'] == '1') {
      file
        ..createSync(recursive: true)
        ..writeAsStringSync(now);
    }
    expect(jsonDecode(file.readAsStringSync()), jsonDecode(now));
  });
}

/// Made-up covers, as the red, green and blue of their pixels.
const _covers = [
  [
    [255, 0, 0],
    [200, 30, 40],
    [0, 0, 255],
  ],
  [
    [12, 90, 60],
    [250, 250, 250],
    [30, 160, 90],
  ],
  [
    [240, 200, 20],
    [90, 20, 120],
  ],
  [
    [120, 120, 120],
    [0, 0, 0],
  ],
];

Future<Map<String, Object?>> _expected() async => {
  'themes': [
    for (final theme in AppThemeChoice.values)
      {
        'theme': theme.name,
        'songStyle': songStyleOf(theme).name.toUpperCase(),
        'ownLight': widgetColoursOf(theme, Brightness.light),
        'ownDark': widgetColoursOf(theme, Brightness.dark),
        'songs': [
          for (final hue in [0.0, 47.5, 95.0, 142.5, 190.0, 237.5, 285.0, 332.5])
            {
              'hue': hue,
              'light': widgetColoursOf(theme, Brightness.light, coverHue: hue),
              'dark': widgetColoursOf(theme, Brightness.dark, coverHue: hue),
            },
        ],
      },
  ],
  'covers': [
    for (final pixels in _covers)
      {
        'pixels': pixels,
        'hue': dominantHueOfRgba(
          Uint8List.fromList([
            for (final pixel in pixels) ...[...pixel, 255],
          ]),
        ),
      },
  ],
  'pictureHue': dominantHueOfRgba(
    (await decodeCoverPixels(File('test/fixtures/made_up_cover.jpg').readAsBytesSync()))!,
  ),
  'defaultCovers': [
    for (final songId in [1, 7, 42, 1234567, -3])
      {'songId': songId, 'hue': defaultCoverHue('$songId')},
  ],
};
