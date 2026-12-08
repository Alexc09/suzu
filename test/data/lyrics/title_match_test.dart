import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/lyrics/lrclib_client.dart';
import 'package:music_player/data/lyrics/lyrics_config.dart';
import 'package:music_player/data/lyrics/lyrics_models.dart';

import 'fake_lyrics_http.dart';

// Every title, artist and lyric below is made up.
Map<String, Object?> record(
  String trackName,
  String artistName, {
  int id = 1,
  num? duration = 200,
  String album = '',
  String words = 'paper boats along the river',
  bool instrumental = false,
}) => {
  'id': id,
  'trackName': trackName,
  'artistName': artistName,
  'albumName': album,
  'duration': duration,
  'instrumental': instrumental,
  'plainLyrics': instrumental ? null : words,
  'syncedLyrics': instrumental ? null : '[00:01.00]$words',
};

void main() {
  // The word lists the app ships.
  final config = LyricsConfig.parse(File(LyricsConfig.assetPath).readAsStringSync()).config;
  late FakeLyricsHttp http;

  /// Looks [title] up; every search answers [records].
  Future<LrclibLookup> lookUp(
    String title,
    List<Map<String, Object?>> records, {
    String artist = '',
    int durationSec = 200,
  }) {
    http = FakeLyricsHttp();
    if (artist.isNotEmpty) http.answer(404, '{}');
    for (var i = 0; i < config.lrclib.maxRequestsPerLookup; i++) {
      http.answer(200, jsonEncode(records));
    }
    return LrclibClient(
      http,
      config: config.lrclib,
      titles: config.titles,
      clock: () => DateTime(2026, 12, 8),
      sleep: (_) async {},
    ).lookUp(
      LyricsTrack(
        songId: 1, mediaStoreId: 1, path: '/x.mp3', title: title,
        artist: artist, album: '', durationMs: durationSec * 1000,
      ),
    );
  }

  Matcher isFound({bool timesFit = true}) =>
      isA<LrclibFound>().having((found) => found.timesFit, 'timesFit', timesFit);

  group('the song and artist in a video title are found', () {
    final band = record('Paper Boats', 'Velvet Comet');
    for (final title in [
      'Velvet Comet - Paper Boats (Official Video) [4K]',
      'Paper Boats - Velvet Comet',
      "Velvet Comet (벨벳) 'Paper Boats' Official MV",
      'Velvet Comet「Paper Boats」 Official Music Video',
      '[MV] Velvet Comet _ Paper Boats(종이배) (Feat. Someone)',
      '04. Velvet Comet ｜ Paper Boats ft. Someone Else',
      'Velvet Comet Paper Boats Lyrics',
      'Velvet Comet - Paper Boats M⧸V',
    ]) {
      test(title, () async => expect(await lookUp(title, [band]), isFound()));
    }

    test('in one script of a title that has two', () async {
      const title = '紙船樂隊 Paper Band【河上的船 Boats on a River】Official MV';
      expect(await lookUp(title, [record('河上的船', '紙船樂隊')]), isFound());
      expect(
        [for (final request in http.requests) request.uri.queryParameters],
        [{'q': '紙船樂隊 Paper Band 河上的船 Boats on a River'}],
      );
    });

    test('under a channel name as the artist tag', () async {
      expect(await lookUp('02. Paper Boats', [band], artist: 'Velvet Comet - Topic'), isFound());
    });

    test('by the film it is from', () async {
      const title = 'Paper Boats | Harbour Nights OST';
      final fromFilm = record('Paper Boats', 'Someone', album: 'Harbour Nights (Soundtrack)');
      expect(await lookUp(title, [fromFilm], durationSec: 240), isFound(timesFit: false));
    });
  });

  group('a wrong song is not', () {
    test('another artist, another song, or a longer song name', () async {
      const title = 'Velvet Comet - Paper Boats (Official Audio)';
      for (final wrong in [
        record('Paper Boats', 'Other Band'),
        record('Glass Kites', 'Velvet Comet'),
        record('Paper Boats Again', 'Velvet Comet'),
      ]) {
        expect(await lookUp(title, [wrong]), isA<LrclibNothing>(), reason: '$wrong');
      }
      expect(http.requests.length, lessThanOrEqualTo(config.lrclib.maxRequestsPerLookup));
    });

    test('a version in another language, either way round', () async {
      final japanese = record('Paper Boats -Japanese ver.-', 'Velvet Comet');
      final original = record('Paper Boats', 'Velvet Comet');
      expect(await lookUp('Velvet Comet - Paper Boats', [japanese]), isA<LrclibNothing>());
      const title = 'Velvet Comet - Paper Boats (Japanese Version)';
      expect(await lookUp(title, [original]), isA<LrclibNothing>());
      expect(await lookUp(title, [japanese]), isFound());
      // LRCLIB must be asked for that version, or it sends only the original.
      expect(http.requests.first.uri.queryParameters['q'], contains('japanese'));
    });

    test('a title that says nobody sings, also with an artist tag', () async {
      final sung = record('Paper Boats', 'Velvet Comet');
      for (final title in ['Paper Boats (Instrumental)', 'Paper Boats [Piano]', 'Paper Boats - Piano Cover']) {
        expect(await lookUp(title, [sung], artist: 'Velvet Comet'), isA<LrclibNothing>(), reason: title);
      }
    });

    test('an instrumental record says so', () async {
      final result = await lookUp(
        'Velvet Comet - Harbour Theme',
        [record('Harbour Theme', 'Velvet Comet', instrumental: true)],
      );
      expect((result as LrclibNothing).isInstrumental, isTrue);
    });
  });

  group('a song name alone', () {
    test('is enough when it is long, the length fits and the records agree', () async {
      final records = [
        record('Paper Boats at Dawn', 'Velvet Comet'),
        record('Paper Boats at Dawn', 'A Cover Singer', id: 2, duration: 250),
      ];
      expect(await lookUp('01 Paper Boats at Dawn', records), isFound());
      expect(await lookUp('Paper Boats at Dawn', records, durationSec: 210), isA<LrclibNothing>());
    });

    test('is not when it is short, or names different songs', () async {
      expect(await lookUp('Boats', [record('Boats', 'Velvet Comet')]), isA<LrclibNothing>());
      final different = [
        record('Paper Boats at Dawn', 'Velvet Comet'),
        record('Paper Boats at Dawn', 'Other Band', id: 2, words: 'nothing here is alike'),
      ];
      expect(await lookUp('Paper Boats at Dawn', different), isA<LrclibNothing>());
    });
  });

  test('a length too far off keeps the words only, then nothing; an unknown one the words', () async {
    const title = 'Velvet Comet - Paper Boats (Official Video)';
    final limit = config.titles.maxDurationDifferenceSec;
    LrclibLookup? found = await lookUp(title, [record('Paper Boats', 'Velvet Comet')], durationSec: 203);
    expect(found, isFound());
    found = await lookUp(title, [record('Paper Boats', 'Velvet Comet')], durationSec: 200 + limit);
    expect(found, isFound(timesFit: false));
    found = await lookUp(title, [record('Paper Boats', 'Velvet Comet')], durationSec: 201 + limit);
    expect(found, isA<LrclibNothing>());
    found = await lookUp(title, [record('Paper Boats', 'Velvet Comet', duration: null)]);
    expect(found, isFound(timesFit: false));
  });
}
