import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:music_player/data/lyrics/lyrics_config.dart';
import 'package:music_player/data/lyrics/lyrics_providers.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/platform/fake_song_lyrics_service.dart';
import 'package:music_player/platform/song_lyrics_service.dart';

import '../../data/lyrics/fake_lyrics_http.dart';

/// Shared setup for the lyrics screens: a fake phone reader, fake LRCLIB, a temporary cache
/// folder and a settings store. Every lyric here is made up.

/// Synced lyrics with a translation, word timing and an instrumental gap:
/// 1 s "First made-up line" (translation "Translated line one"), 5 s "Second made-up line"
/// with word times 5 / 6 / 7 s ending at 8 s, then a gap, then 20 s "Third line after a gap".
const String madeUpLrc = '''
[00:01.00]First made-up line
[00:01.00]Translated line one
[00:05.00]<00:05.00>Second <00:06.00>made-up <00:07.00>line<00:08.00>
[00:20.00]Third line after a gap
''';

/// The same lines without times.
const String madeUpPlain =
    'First made-up line\nSecond made-up line\n\nThird line after a gap';

/// An LRCLIB answer for /api/get.
String lrclibAnswer({
  String? synced,
  String? plain,
  bool instrumental = false,
}) => jsonEncode({
  'id': 11,
  'trackName': 'Paper Lanterns',
  'artistName': 'Made-Up Artist 1',
  'albumName': 'Made-Up Album 1',
  'duration': 200,
  'instrumental': instrumental,
  'plainLyrics': plain,
  'syncedLyrics': synced,
});

class LyricsFakes {
  LyricsFakes({bool isOnlineOn = false})
    : settings = InMemorySettingsStore({'lyrics.onlineLookup': isOnlineOn}),
      folder = Directory.systemTemp.createTempSync('lyrics_screen_test');

  final FakeSongLyricsService files = FakeSongLyricsService();
  final FakeLyricsHttp http = FakeLyricsHttp();
  final InMemorySettingsStore settings;
  final Directory folder;

  /// The phone has [text] as the `.lrc` file of the song with [mediaStoreId].
  void lrcFile(int mediaStoreId, String text) =>
      files.lyricsByMediaStoreId[mediaStoreId] = SongLyricsFiles(
        lrcFileText: text,
      );

  List<Override> get overrides => [
    lyricsFilesServiceProvider.overrideWithValue(files),
    lyricsConfigProvider.overrideWith(
      (ref) async =>
          const LyricsConfig(lrclib: LrclibConfig(minGapBetweenRequestsMs: 0)),
    ),
    lyricsHttpProvider.overrideWith((ref) async => http),
    lyricsCacheFolderProvider.overrideWithValue(() async => folder),
    sharedSettingsStoreProvider.overrideWithValue(settings),
  ];

  void dispose() {
    if (folder.existsSync()) folder.deleteSync(recursive: true);
  }
}
