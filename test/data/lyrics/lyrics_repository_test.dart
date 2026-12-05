import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/lyrics/lyrics_config.dart';
import 'package:music_player/data/lyrics/lyrics_http.dart';
import 'package:music_player/data/lyrics/lyrics_models.dart';
import 'package:music_player/data/lyrics/lyrics_providers.dart';
import 'package:music_player/data/lyrics/lyrics_repository.dart';
import 'package:music_player/data/lyrics/lyrics_settings.dart';
import 'package:music_player/data/lyrics/online_lyrics_result.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/platform/fake_song_lyrics_service.dart';
import 'package:music_player/platform/song_lyrics_service.dart';

import 'fake_lyrics_http.dart';

// Every title, artist and lyric below is made up.
const track = LyricsTrack(
  songId: 5,
  mediaStoreId: 105,
  path: '/storage/emulated/0/Music/Test/lanterns.mp3',
  title: 'Lanterns',
  artist: 'The Made Up Band',
  album: 'Night Market',
  durationMs: 150000,
);

String lrclibRecord({String? synced, String? plain, bool instrumental = false}) => jsonEncode({
  'id': 11,
  'trackName': 'Lanterns',
  'artistName': 'The Made Up Band',
  'albumName': 'Night Market',
  'duration': 150,
  'instrumental': instrumental,
  'plainLyrics': plain,
  'syncedLyrics': synced,
});

void main() {
  late Directory folder;
  late FakeLyricsHttp http;
  late FakeSongLyricsService files;
  late InMemorySettingsStore settings;
  late ProviderContainer container;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('lyrics_repository_test');
    http = FakeLyricsHttp();
    files = FakeSongLyricsService();
    settings = InMemorySettingsStore({'lyrics.onlineLookup': true});
    container = ProviderContainer(
      overrides: [
        lyricsFilesServiceProvider.overrideWithValue(files),
        lyricsConfigProvider.overrideWith(
          (ref) async => const LyricsConfig(lrclib: LrclibConfig(minGapBetweenRequestsMs: 0)),
        ),
        lyricsHttpProvider.overrideWith((ref) async => http),
        lyricsCacheFolderProvider.overrideWithValue(() async => folder),
        sharedSettingsStoreProvider.overrideWithValue(settings),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 6)),
      ],
    );
  });

  tearDown(() {
    container.dispose();
    folder.deleteSync(recursive: true);
  });

  Future<LyricsRepository> repository() => container.read(lyricsRepositoryProvider.future);

  void phoneHas(SongLyricsFiles found) => files.lyricsByMediaStoreId[track.mediaStoreId] = found;

  group('lyricsFor (never online)', () {
    test('the .lrc file wins over the tags', () async {
      phoneHas(const SongLyricsFiles(
        lrcFileText: '[00:01.00]From the lrc file',
        embeddedText: '[00:01.00]From the tag',
      ));
      final lyrics = await (await repository()).lyricsFor(track) as SyncedLyrics;
      expect(lyrics.source, LyricsSource.lrcFile);
      expect(lyrics.lines.single.text, 'From the lrc file');
    });

    test('an .lrc file without times is plain text', () async {
      phoneHas(const SongLyricsFiles(lrcFileText: 'Just words'));
      final lyrics = await (await repository()).lyricsFor(track);
      expect(lyrics, isA<PlainLyrics>());
      expect(lyrics!.source, LyricsSource.lrcFile);
    });

    test('LRC text in the tag beats SYLT, SYLT beats plain tag text', () async {
      const sylt = [TimedLyricText(startMs: 1000, text: 'From SYLT')];
      phoneHas(const SongLyricsFiles(
        embeddedText: '[00:01.00]LRC in the tag',
        embeddedTimedLines: sylt,
      ));
      final repo = await repository();
      expect((await repo.lyricsFor(track) as SyncedLyrics).lines.single.text, 'LRC in the tag');

      phoneHas(const SongLyricsFiles(embeddedText: 'Plain tag words', embeddedTimedLines: sylt));
      expect((await repo.lyricsFor(track) as SyncedLyrics).lines.single.text, 'From SYLT');

      phoneHas(const SongLyricsFiles(embeddedText: 'Plain tag words'));
      final plain = await repo.lyricsFor(track) as PlainLyrics;
      expect(plain.lines, ['Plain tag words']);
      expect(plain.source, LyricsSource.embeddedTag);
    });

    test('lyrics found online earlier come last; nothing gives null; no request sent', () async {
      final repo = await repository();
      expect(await repo.lyricsFor(track), isNull);
      http.answer(200, lrclibRecord(synced: '[00:02.00]Lanterns over the water'));
      await repo.findOnline(track);
      http.requests.clear();
      final saved = await repo.lyricsFor(track);
      expect(saved!.source, LyricsSource.lrclib);
      expect(http.requests, isEmpty);
    });
  });

  group('findOnline', () {
    test('refuses while online lookups are off, without any request', () async {
      settings.saved = {};
      expect(await (await repository()).findOnline(track), const OnlineLyricsTurnedOff());
      expect(http.requests, isEmpty);
    });

    test('obeys the switch the moment it changes', () async {
      final repo = await repository();
      await container.read(lyricsSettingsProvider.notifier).setOnlineLookup(false);
      expect(await repo.findOnline(track), const OnlineLyricsTurnedOff());
    });

    test('synced lyrics are preferred, saved, and answered from the phone next time', () async {
      http.answer(200, lrclibRecord(synced: '[00:02.00]Lanterns', plain: 'Lanterns'));
      final repo = await repository();
      final found = await repo.findOnline(track) as OnlineLyricsFound;
      expect(found.isSynced, isTrue);
      expect(await repo.findOnline(track), found);
      expect(http.requests, hasLength(1));
      expect(await repo.allStoredLines(), hasLength(1));
    });

    test('plain lyrics when LRCLIB has no timing', () async {
      http.answer(200, lrclibRecord(plain: 'Lanterns\nover the water'));
      final found = await (await repository()).findOnline(track) as OnlineLyricsFound;
      expect(found.isSynced, isFalse);
    });

    test('"not found" is remembered; "Search again" asks again', () async {
      http.answer(404, '{"name":"TrackNotFound"}');
      http.answer(200, '[]');
      final repo = await repository();
      expect(await repo.findOnline(track), const OnlineLyricsNotFound());
      expect(await repo.findOnline(track), const OnlineLyricsNotFound());
      expect(http.requests, hasLength(2));
      expect(await repo.savedOnlineResult(track), const OnlineLyricsNotFound());

      http.answer(200, lrclibRecord(synced: '[00:02.00]Found at last'));
      final again = await repo.findOnline(track, bypassNotFound: true);
      expect(again, isA<OnlineLyricsFound>());
    });

    test('instrumental is a distinct "not found"', () async {
      http.answer(200, lrclibRecord(instrumental: true));
      expect(
        await (await repository()).findOnline(track),
        const OnlineLyricsNotFound(isInstrumental: true),
      );
    });

    test('no internet and unreachable are reported and not remembered', () async {
      final repo = await repository();
      http.fail(LyricsHttpFailure.noInternet);
      expect(await repo.findOnline(track), const OnlineLyricsNoInternet());
      http.answer(503, 'busy');
      expect(await repo.findOnline(track), isA<OnlineLyricsUnreachable>());
      expect(await repo.savedOnlineResult(track), isNull);
    });
  });

  test('without wiring, the files service fails loudly', () {
    final bare = ProviderContainer();
    addTearDown(bare.dispose);
    expect(() => bare.read(lyricsFilesServiceProvider), throwsA(anything));
  });
}
