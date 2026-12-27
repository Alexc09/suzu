import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/lyrics/lyrics_cache.dart';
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

import '../test_kit.dart';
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

String lrclibRecord({
  String? synced,
  String? plain,
  bool instrumental = false,
  String? wordTimed,
}) => jsonEncode({
  'id': 11,
  'trackName': 'Lanterns',
  'artistName': 'The Made Up Band',
  'albumName': 'Night Market',
  'duration': 150,
  'instrumental': instrumental,
  'plainLyrics': plain,
  'syncedLyrics': synced,
  'hasWordSync': wordTimed != null,
  'lyricsfile': wordTimed ?? "version: '1.0'",
});

const wordTimedLyricsfile = '''
version: '1.0'
lines:
- text: Lanterns glow
  start_ms: 2000
  end_ms: 3200
  words:
  - {text: 'Lanterns ', start_ms: 2000}
  - {text: glow, start_ms: 2750}
- text: over the water
  start_ms: 4000
''';

void main() {
  late Directory folder;
  late FakeLyricsHttp http;
  late FakeSongLyricsService files;
  late InMemorySettingsStore settings;
  late ProviderContainer container;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('lyrics_repository_test');
    final db = inMemoryDatabase();
    addTearDown(db.close);
    http = FakeLyricsHttp();
    files = FakeSongLyricsService();
    settings = InMemorySettingsStore({'lyrics.onlineLookup': true});
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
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
      phoneHas(
        const SongLyricsFiles(
          lrcFileText: '[00:01.00]From the lrc file',
          embeddedText: '[00:01.00]From the tag',
        ),
      );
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

    test('an .lrc file with only facts or empty times does not hide the tag\'s lyrics', () async {
      for (final text in [
        '[ti:Lanterns]\n[ar:The Made Up Band]\n[au: instrumental]',
        '[offset:+200]\n[00:01.00]\n[00:04.00][00:09.00]\n',
      ]) {
        phoneHas(SongLyricsFiles(lrcFileText: text, embeddedText: 'Real words'));
        final found = await (await repository()).lyricsFor(track);
        expect(found, isA<PlainLyrics>().having((l) => l.lines, 'lines', ['Real words']));
      }
    });

    test('LRC text in the tag beats SYLT, SYLT beats plain tag text', () async {
      const sylt = [TimedLyricText(startMs: 1000, text: 'From SYLT')];
      phoneHas(
        const SongLyricsFiles(embeddedText: '[00:01.00]LRC in the tag', embeddedTimedLines: sylt),
      );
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

    group('switched off while a lookup runs:', () {
      /// Turns the switch off while request [turnOffAt] is on its way.
      void turnOffDuring(int turnOffAt) => http.onRequest = () async {
        if (http.requests.length < turnOffAt) return;
        await container.read(lyricsSettingsProvider.notifier).setOnlineLookup(false);
      };

      for (final turnOffAt in [1, 2]) {
        test('after request $turnOffAt no other goes out, and nothing is remembered', () async {
          turnOffDuring(turnOffAt);
          http
            ..answer(404, '{}')
            ..answer(200, '[]');
          final repo = await repository();
          expect(await repo.findOnline(track), const OnlineLyricsTurnedOff());
          expect(http.requests, hasLength(turnOffAt));
          expect(await repo.savedOnlineResult(track), isNull);
        });
      }

      test('a server that asks to wait is not asked again', () async {
        turnOffDuring(1);
        http.answer(429, '', retryAfterSec: 0);
        expect(await (await repository()).findOnline(track), const OnlineLyricsTurnedOff());
        expect(http.requests, hasLength(1));
      });

      test('a request that then fails is no error', () async {
        turnOffDuring(1);
        http.fail(LyricsHttpFailure.noInternet);
        expect(await (await repository()).findOnline(track), const OnlineLyricsTurnedOff());
      });
    });

    test('synced lyrics are preferred, saved, and answered from the phone next time', () async {
      http.answer(200, lrclibRecord(synced: '[00:02.00]Lanterns', plain: 'Lanterns'));
      final repo = await repository();
      final found = await repo.findOnline(track) as OnlineLyricsFound;
      expect(found.isSynced, isTrue);
      expect(await repo.findOnline(track), found);
      expect(http.requests, hasLength(1));
      expect(await repo.storedLinesOf([track]), hasLength(1));
    });

    test('word times are used, saved and read back, and Search gets clean lines', () async {
      http.answer(
        200,
        lrclibRecord(
          synced: '[00:02.00]Lanterns glow\n[00:04.00]over the water',
          plain: 'Lanterns glow',
          wordTimed: wordTimedLyricsfile,
        ),
      );
      final repo = await repository();
      final found = await repo.findOnline(track) as OnlineLyricsFound;
      expect(found.lyrics.hasWordTiming, isTrue);
      expect((found.lyrics as SyncedLyrics).lines.first.words, const [
        LyricWord(text: 'Lanterns ', startMs: 2000, endMs: 2750),
        LyricWord(text: 'glow', startMs: 2750, endMs: 3200),
      ]);
      expect(await repo.lyricsFor(track), found.lyrics);
      expect(await repo.storedLinesOf([track]), const [
        StoredLyricLine(songId: 5, text: 'Lanterns glow', startMs: 2000),
        StoredLyricLine(songId: 5, text: 'over the water', startMs: 4000),
      ]);
      expect(http.requests, hasLength(1));
    });

    test('lyrics that are only in the Lyricsfile are found without a search', () async {
      http.answer(200, lrclibRecord(wordTimed: wordTimedLyricsfile));
      final found = await (await repository()).findOnline(track) as OnlineLyricsFound;
      expect(found.lyrics.hasWordTiming, isTrue);
    });

    test('a broken Lyricsfile falls back to line times, then to plain', () async {
      final repo = await repository();
      http.answer(200, lrclibRecord(synced: '[00:02.00]Lanterns', wordTimed: 'lines: ['));
      final synced = await repo.findOnline(track) as OnlineLyricsFound;
      expect((synced.isSynced, synced.lyrics.hasWordTiming), (true, false));

      folder.listSync().single.deleteSync();
      http.answer(200, lrclibRecord(plain: 'Lanterns', wordTimed: 'lines: ['));
      expect((await repo.findOnline(track) as OnlineLyricsFound).isSynced, isFalse);
    });

    test('plain lyrics when LRCLIB has no timing', () async {
      http.answer(200, lrclibRecord(plain: 'Lanterns\nover the water'));
      final found = await (await repository()).findOnline(track) as OnlineLyricsFound;
      expect(found.isSynced, isFalse);
    });

    test('the right song in another length is shown and saved without its times', () async {
      const video = LyricsTrack(
        songId: 6,
        mediaStoreId: 106,
        path: '/v.mp3',
        title: 'The Made Up Band - Lanterns (Official Video)',
        artist: '',
        album: '',
        durationMs: 171000,
      );
      // Its plain lyrics hold times too, as some records' do.
      const timed = '[00:02.00]Lanterns glow\n[00:04.00]over the water';
      http.answer(200, '[${lrclibRecord(synced: timed, plain: timed)}]');
      final repo = await repository();
      final found = await repo.findOnline(video) as OnlineLyricsFound;
      expect((found.lyrics as PlainLyrics).lines, ['Lanterns glow', 'over the water']);
      expect(await repo.lyricsFor(video), found.lyrics);
    });

    test('"not found" is remembered; "Search again" asks again', () async {
      http.answer(404, '{"name":"TrackNotFound"}');
      for (var i = 0; i < 3; i++) {
        http.answer(200, '[]');
      }
      final repo = await repository();
      expect(await repo.findOnline(track), const OnlineLyricsNotFound());
      expect(await repo.findOnline(track), const OnlineLyricsNotFound());
      expect(http.requests, hasLength(4));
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
