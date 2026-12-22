import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/lyrics/lrclib_client.dart';
import 'package:music_player/data/lyrics/lrclib_record.dart';
import 'package:music_player/data/lyrics/lyrics_config.dart';
import 'package:music_player/data/lyrics/lyrics_http.dart';
import 'package:music_player/data/lyrics/lyrics_models.dart';

import 'fake_lyrics_http.dart';

// Every title, artist and lyric below is made up.
const track = LyricsTrack(
  songId: 1,
  mediaStoreId: 101,
  path: '/storage/emulated/0/Music/Test/paper boats.mp3',
  title: 'Paper Boats',
  artist: 'The Made Up Band',
  album: 'Harbour Songs',
  durationMs: 201400,
);

Map<String, Object?> record({
  int id = 7,
  String trackName = 'Paper Boats',
  String artistName = 'The Made Up Band',
  num? duration = 201,
  bool instrumental = false,
  String? plain = 'Paper boats along the river',
  String? synced = '[00:01.00]Paper boats along the river',
  String? wordTimed,
}) => {
  'id': id,
  'name': trackName,
  'trackName': trackName,
  'artistName': artistName,
  'albumName': 'Harbour Songs',
  'duration': duration,
  'instrumental': instrumental,
  'hasWordSync': wordTimed != null,
  'plainLyrics': plain,
  'syncedLyrics': synced,
  'lyricsfile': wordTimed ?? "version: '1.0'",
};

const wordTimedLyricsfile = '''
version: '1.0'
lines:
- text: Paper boats
  start_ms: 1000
  words:
  - {text: 'Paper ', start_ms: 1000}
  - {text: boats, start_ms: 1500}
''';

const notFoundBody =
    '{"message":"Failed to find specified track","name":"TrackNotFound","statusCode":404}';

void main() {
  late FakeLyricsHttp http;
  late DateTime now;
  late List<Duration> sleeps;
  late LrclibClient client;

  LrclibClient makeClient({LrclibConfig config = const LrclibConfig()}) => LrclibClient(
    http,
    config: config,
    clock: () => now,
    sleep: (duration) async {
      sleeps.add(duration);
      now = now.add(duration);
    },
    random: () => 0.5,
  );

  setUp(() {
    http = FakeLyricsHttp();
    now = DateTime(2026, 12, 6, 12);
    sleeps = [];
    client = makeClient();
  });

  test(
    'sends /api/get with title, artist, album and rounded length, and a generic User-Agent',
    () async {
      http.answer(200, jsonEncode(record()));
      final found = await client.lookUp(track, isAllowed: () async => true);
      expect(found, isA<LrclibFound>());
      expect((found as LrclibFound).record.id, 7);
      final request = http.requests.single;
      expect(request.uri.scheme, 'https');
      expect(request.uri.host, 'lrclib.net');
      expect(request.uri.path, '/api/get');
      expect(request.uri.queryParameters, {
        'track_name': 'Paper Boats',
        'artist_name': 'The Made Up Band',
        'album_name': 'Harbour Songs',
        'duration': '201',
      });
      expect(request.headers, {'User-Agent': const LrclibConfig().userAgent});
    },
  );

  test('an instrumental record is "nothing", marked instrumental, without a search', () async {
    http.answer(200, jsonEncode(record(instrumental: true, plain: null, synced: null)));
    final result = await client.lookUp(track, isAllowed: () async => true);
    expect(result, isA<LrclibNothing>());
    expect((result as LrclibNothing).isInstrumental, isTrue);
    expect(http.requests, hasLength(1));
  });

  group('search fallback', () {
    test('a 404 from get searches with title and artist and picks the matching record', () async {
      http.answer(404, notFoundBody);
      http.answer(
        200,
        jsonEncode([
          record(id: 1, trackName: 'Paper Boats', artistName: 'Someone Else'),
          record(id: 2, trackName: 'Paper Boats (Live)', duration: 260),
          record(id: 3, trackName: 'Paper Boats (Live)', duration: 203),
          record(id: 4, trackName: 'Paper Boatswain'),
        ]),
      );
      final result = await client.lookUp(track, isAllowed: () async => true);
      expect((result as LrclibFound).record.id, 3);
      expect(http.requests.last.uri.path, '/api/search');
      expect(http.requests.last.uri.queryParameters, {
        'track_name': 'Paper Boats',
        'artist_name': 'The Made Up Band',
      });
    });

    test('nothing close enough is "nothing"', () async {
      http.answer(404, notFoundBody);
      for (var i = 0; i < 3; i++) {
        http.answer(200, jsonEncode([record(trackName: 'Other Song')]));
      }
      expect(await client.lookUp(track, isAllowed: () async => true), isA<LrclibNothing>());
    });

    test('a song without an artist goes straight to search, with the title only', () async {
      const noArtist = LyricsTrack(
        songId: 2,
        mediaStoreId: 102,
        path: '/x.mp3',
        title: 'Paper Boats',
        artist: '',
        album: '',
        durationMs: 201000,
      );
      http.answer(200, jsonEncode([record()]));
      expect(await client.lookUp(noArtist, isAllowed: () async => true), isA<LrclibFound>());
      expect(http.requests.single.uri.queryParameters, {'track_name': 'Paper Boats'});
    });
  });

  group('a Lyricsfile that would keep the parser busy for minutes', () {
    // Each "]" is text in quotes, so the brackets stay open.
    final hostile = '["]",' * 50000;
    const shortDeadline = LrclibConfig(wordTimesDeadlineMs: 1000);

    test('is given up at the deadline: line times are used, and the next lookup works', () async {
      client = makeClient(config: shortDeadline);
      http.answer(200, jsonEncode(record(id: 1, wordTimed: hostile)));
      final watch = Stopwatch()..start();
      final first = (await client.lookUp(track, isAllowed: () async => true) as LrclibFound).record;
      expect(
        watch.elapsedMilliseconds,
        inInclusiveRange(1000, 10000),
        reason: 'ended by the deadline',
      );
      expect(first.hasWordSyncedLyrics, isFalse);
      expect(first.syncedLyrics, '[00:01.00]Paper boats along the river');

      http.answer(200, jsonEncode(record(id: 2, wordTimed: wordTimedLyricsfile)));
      final second =
          (await client.lookUp(track, isAllowed: () async => true) as LrclibFound).record;
      expect(second.id, 2);
      expect(second.hasWordSyncedLyrics, isTrue);
    });

    test('in a search, the other results are still found', () async {
      client = makeClient(config: shortDeadline);
      http.answer(404, notFoundBody);
      http.answer(
        200,
        jsonEncode([record(id: 1, trackName: 'Other Song', wordTimed: hostile), record(id: 2)]),
      );
      expect((await client.lookUp(track, isAllowed: () async => true) as LrclibFound).record.id, 2);
    });
  });

  test('a lookup uses the configured limits for word times that disagree', () async {
    final answer = jsonEncode(
      record(synced: '[00:01.80]Paper boats', wordTimed: wordTimedLyricsfile),
    );
    http.answer(200, answer);
    expect(
      (await client.lookUp(track, isAllowed: () async => true) as LrclibFound)
          .record
          .hasWordSyncedLyrics,
      isFalse,
    );
    client = makeClient(config: const LrclibConfig(wordTimesMaxDifferenceMs: 800));
    http.answer(200, answer);
    expect(
      (await client.lookUp(track, isAllowed: () async => true) as LrclibFound)
          .record
          .hasWordSyncedLyrics,
      isTrue,
    );
  });

  group('failures', () {
    test('offline is no internet; a timeout is unreachable', () async {
      http.fail(LyricsHttpFailure.noInternet);
      expect(
        (await client.lookUp(track, isAllowed: () async => true) as LrclibFailed).failure,
        LyricsHttpFailure.noInternet,
      );
      http.fail(LyricsHttpFailure.unreachable);
      expect(
        (await client.lookUp(track, isAllowed: () async => true) as LrclibFailed).failure,
        LyricsHttpFailure.unreachable,
      );
    });

    test('a 500 or a broken body is unreachable', () async {
      http.answer(500, 'oops');
      expect(
        (await client.lookUp(track, isAllowed: () async => true) as LrclibFailed).failure,
        LyricsHttpFailure.unreachable,
      );
      http.answer(200, '<html>not json</html>');
      expect(await client.lookUp(track, isAllowed: () async => true), isA<LrclibFailed>());
      http.answer(404, notFoundBody);
      http.answer(200, '{"not": "a list"}');
      expect(await client.lookUp(track, isAllowed: () async => true), isA<LrclibFailed>());
    });
  });

  group('politeness', () {
    test('requests wait the minimum gap after the last one', () async {
      http.answer(404, notFoundBody);
      for (var i = 0; i < 3; i++) {
        http.answer(200, '[]');
      }
      await client.lookUp(track, isAllowed: () async => true);
      expect(sleeps, List.filled(3, const Duration(milliseconds: 500)));
    });

    test('lookups run one at a time', () async {
      http.answer(200, jsonEncode(record(id: 1)));
      http.answer(200, jsonEncode(record(id: 2)));
      final both = await Future.wait([
        client.lookUp(track, isAllowed: () async => true),
        client.lookUp(track, isAllowed: () async => true),
      ]);
      expect([for (final r in both) (r as LrclibFound).record.id], [1, 2]);
      expect(sleeps, [const Duration(milliseconds: 500)]);
    });

    test(
      'a short Retry-After on 429 is waited out (with jitter) and the request sent again',
      () async {
        http.answer(429, '{"name":"RateLimitExceeded"}', retryAfterSec: 2);
        http.answer(200, jsonEncode(record()));
        expect(await client.lookUp(track, isAllowed: () async => true), isA<LrclibFound>());
        // 2 s × (1 + 0.3 × 0.5 jitter) = 2.3 s.
        expect(sleeps, [const Duration(milliseconds: 2300)]);
        expect(http.requests, hasLength(2));
      },
    );

    test(
      'a long Retry-After ends the lookup, and later lookups send nothing until it passed',
      () async {
        http.answer(429, '', retryAfterSec: 120);
        expect(await client.lookUp(track, isAllowed: () async => true), isA<LrclibFailed>());
        expect(await client.lookUp(track, isAllowed: () async => true), isA<LrclibFailed>());
        expect(http.requests, hasLength(1));
        now = now.add(const Duration(seconds: 140));
        http.answer(200, jsonEncode(record()));
        expect(await client.lookUp(track, isAllowed: () async => true), isA<LrclibFound>());
      },
    );

    test('a second 429 after the retry gives up', () async {
      http.answer(429, '', retryAfterSec: 1);
      http.answer(429, '', retryAfterSec: 1);
      expect(await client.lookUp(track, isAllowed: () async => true), isA<LrclibFailed>());
      expect(http.requests, hasLength(2));
    });
  });

  group('bestSearchMatch', () {
    List<LrclibRecord> records(List<Map<String, Object?>> maps) => [
      for (final map in maps) LrclibRecord.fromJson(map)!,
    ];

    test('prefers synced over plain, then the closer length, then the lower id', () {
      final best = bestSearchMatch(
        records([
          record(id: 9, synced: null),
          record(id: 8, duration: 203),
          record(id: 5, duration: 200),
          record(id: 4, duration: 200),
        ]),
        track,
        maxDurationDifferenceSec: 3,
      );
      expect(best!.id, 4);
    });

    LrclibRecord? best(List<Map<String, Object?>> maps) =>
        bestSearchMatch(records(maps), track, maxDurationDifferenceSec: 3);

    test('word times beat a closer length, but not a closer title', () {
      final wordTimed = record(id: 2, duration: 203, wordTimed: wordTimedLyricsfile);
      expect(best([record(id: 1), wordTimed])!.id, 2);
      final otherTitle = record(
        id: 3,
        trackName: 'Paper Boats Again',
        wordTimed: wordTimedLyricsfile,
      );
      expect(best([record(id: 1), otherTitle])!.id, 1);
    });

    test('word times that disagree with the record\'s own line times earn no preference', () {
      final disagreeing = record(
        id: 2,
        duration: 203,
        synced: '[00:06.00]Paper boats',
        wordTimed: wordTimedLyricsfile,
      );
      expect(best([record(id: 1), disagreeing])!.id, 1);
      expect(best([disagreeing])!.hasWordSyncedLyrics, isFalse);
      expect(best([disagreeing])!.hasSyncedLyrics, isTrue);
    });

    test('a Lyricsfile that gives no word times earns no preference', () {
      expect(best([record(id: 1), record(id: 2, duration: 203, wordTimed: 'lines: [')])!.id, 1);
    });

    test('lyrics that are only in the Lyricsfile count as synced', () {
      final onlyLyricsfile = record(
        id: 2,
        plain: null,
        synced: null,
        wordTimed: wordTimedLyricsfile,
      );
      expect(best([record(id: 1, synced: null), onlyLyricsfile])!.id, 2);
    });

    test('a record with lyrics beats an instrumental one', () {
      final best = bestSearchMatch(
        records([record(id: 1, instrumental: true, synced: null, plain: null), record(id: 2)]),
        track,
        maxDurationDifferenceSec: 3,
      );
      expect(best!.id, 2);
    });

    test('matchKey ignores case, brackets and punctuation', () {
      expect(matchKey('Paper Boats (2010 Remaster)'), 'paper boats');
      expect(matchKey('PAPER-BOATS!'), 'paper boats');
      expect(matchKey('(Intro)'), 'intro');
    });
  });
}
