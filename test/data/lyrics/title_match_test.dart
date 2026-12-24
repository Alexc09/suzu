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
    String album = '',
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
        songId: 1,
        mediaStoreId: 1,
        path: '/x.mp3',
        title: title,
        artist: artist,
        album: album,
        durationMs: durationSec * 1000,
      ),
      isAllowed: () async => true,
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
        [
          {'q': '紙船樂隊 Paper Band 河上的船 Boats on a River'},
        ],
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
      for (final title in [
        'Paper Boats (Instrumental)',
        'Paper Boats [Piano]',
        'Paper Boats - Piano Cover',
      ]) {
        expect(
          await lookUp(title, [sung], artist: 'Velvet Comet'),
          isA<LrclibNothing>(),
          reason: title,
        );
      }
    });

    test('an instrumental record says so', () async {
      final result = await lookUp('Velvet Comet - Harbour Theme', [
        record('Harbour Theme', 'Velvet Comet', instrumental: true),
      ]);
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

    test('is not when two different songs have its length', () async {
      final records = [
        for (var id = 1; id <= 3; id++) record('Paper Boats', 'Velvet Comet', id: id),
        record('Paper Boats', 'Other Band', id: 4, words: 'nothing here is alike'),
      ];
      expect(await lookUp('Paper Boats', records), isA<LrclibNothing>());
      records.last['duration'] = 260;
      expect(await lookUp('Paper Boats', records), isFound());
    });

    test('is enough when it is short and several records of one song are that long', () async {
      final boats = [
        for (var id = 1; id <= 3; id++) record('Boats', 'Velvet Comet', id: id),
        record('Boats', 'Other Band', id: 4, duration: 260, words: 'nothing here is alike'),
      ];
      expect(await lookUp('Boats', boats, durationSec: 201), isFound());
      expect(await lookUp('Boats', boats, durationSec: 202), isA<LrclibNothing>());
      expect(await lookUp('Boats', boats.sublist(1)), isA<LrclibNothing>());
      expect(await lookUp('Boats', boats, artist: 'Garage Neighbours'), isA<LrclibNothing>());
      expect(await lookUp('Garage Neighbours - Boats', boats), isA<LrclibNothing>());
      boats.last['duration'] = 202;
      expect(await lookUp('Boats', boats), isA<LrclibNothing>());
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

  group('names as downloads write them', () {
    final fromFilm = record('Paper Boats', 'Velvet Comet', album: 'Harbour Nights OP Single');

    test('a song after a film and "OP", "Ending 2" or "OST 04", also in brackets', () async {
      for (final title in [
        'Harbour Nights OP Paper Boats Full HQ',
        'Harbour Nights Ending 2 Paper Boats',
        'Harbour Nights OST 04 - Paper Boats',
        'Harbour Nights OST - 04 Paper Boats',
        'Harbour Nights OP [Paper Boats] HD FULL',
      ]) {
        expect(await lookUp(title, [fromFilm]), isFound(), reason: title);
        await lookUp(title, []);
        expect(
          [for (final request in http.requests) request.uri.queryParameters['q']],
          contains('Paper Boats harbour nights'),
          reason: title,
        );
        final other = record('Paper Boats', 'Other Band', album: 'Quiet Streets');
        expect(await lookUp(title, [other], durationSec: 230), isA<LrclibNothing>(), reason: title);
      }
    });

    test('"Ed" in a name is no ending', () async {
      final ed = record('Paper Boats', 'Ed Lantern');
      expect(await lookUp('Ed Lantern - Paper Boats', [ed]), isFound());
      expect(http.requests.first.uri.queryParameters['q'], 'Ed Lantern Paper Boats');
    });

    test('a film without any word that says so, when the length fits', () async {
      const title = 'Harbour Nights - Paper Boats';
      expect(await lookUp(title, [fromFilm]), isFound());
      expect(await lookUp(title, [fromFilm], durationSec: 230), isA<LrclibNothing>());
    });

    test('"Song by Artist", but "by" may be in the name', () async {
      const title = 'Paper Boats by Velvet Comet (Full Version)';
      expect(await lookUp(title, [record('Paper Boats', 'Velvet Comet')]), isFound());
      expect(await lookUp(title, [record('Paper Boats', 'Other Band')]), isA<LrclibNothing>());
      expect(
        await lookUp('Sailing by Night', [record('Sailing by Night', 'Other Band')]),
        isFound(),
      );
    });

    test('a dash without spaces, half a bracket, and a video id', () async {
      final band = record('紙の船', 'Velvet Comet');
      for (final title in [
        'Velvet Comet-紙の船',
        'Velvet Comet- 紙の船',
        'Velvet Comet「紙の船',
        'Velvet Comet - 紙の船 [aB3_xY-9zQ1]',
      ]) {
        expect(await lookUp(title, [band]), isFound(), reason: title);
        expect(http.requests.first.uri.queryParameters['q'], 'Velvet Comet 紙の船', reason: title);
      }
    });

    test('brackets in brackets, and a title cut off in a bracket', () async {
      final nested = record('Kami (紙の船 (Kami))', 'Velvet Comet (ベルベット)');
      expect(await lookUp('Velvet Comet - 紙の船', [nested]), isFound());
      expect(
        await lookUp('Velvet Comet - Paper Boats (Official Vid', [
          record('Paper Boats', 'Velvet Comet'),
        ]),
        isFound(),
      );
      expect(await lookUp('Kami (紙の船の歌', [record('紙の船の歌', 'Velvet Comet')]), isFound());
    });

    test('a guest in the record\'s brackets is not its song', () async {
      final guest = record('Glass Kites (友だち X Velvet Comet (ベルベット))', 'Velvet Comet');
      expect(await lookUp('Velvet Comet / ベルベット - Paper Boats', [guest]), isA<LrclibNothing>());
    });

    test('both spellings of the name, and spaces in other places', () async {
      expect(await lookUp('Kami (紙の船の歌)', [record('紙の船の歌', 'Velvet Comet')]), isFound());
      expect(await lookUp('Kami no Fune紙の船の歌cover', [record('紙の船の歌', 'Velvet Comet')]), isFound());
      expect(
        await lookUp('Velvet Comet - Paperboats', [record('Paper Boats', 'VelvetComet')]),
        isA<LrclibNothing>(),
        reason: 'the artist must match word for word',
      );
      expect(
        await lookUp('Velvet Comet - Paperboats', [record('Paper Boats', 'Velvet Comet')]),
        isFound(),
      );
    });

    test('a guest of the record, and a longer song name that starts the same', () async {
      final guest = record('Paper Boats', 'Producer P feat. Velvet Comet');
      expect(await lookUp('Velvet Comet - Paper Boats', [guest]), isFound());
      expect(
        await lookUp('Velvet Comet Paper Boats Again', [record('Paper Boats', 'Velvet Comet')]),
        isA<LrclibNothing>(),
      );
    });
  });

  group('the folder (the album tag without one)', () {
    const title = 'Boats';
    final fromFilm = record('Boats', 'Velvet Comet', album: 'Harbour Nights OST Part 2');

    test('finds a short name, when the length fits', () async {
      expect(await lookUp(title, [fromFilm], album: 'Harbour Nights'), isFound());
      expect(
        await lookUp(title, [fromFilm], album: 'Harbour Nights', durationSec: 210),
        isA<LrclibNothing>(),
      );
      expect([
        for (final request in http.requests) request.uri.queryParameters,
      ], contains(equals({'q': 'Boats harbour nights'})));
    });

    test('says nothing when it is another film or only "Music"', () async {
      expect(await lookUp(title, [fromFilm], album: 'Quiet Streets'), isA<LrclibNothing>());
      final plain = record('Boats', 'Velvet Comet', album: 'Music');
      expect(await lookUp(title, [plain], album: 'Music'), isA<LrclibNothing>());
      expect(http.requests, hasLength(1));
    });
  });

  test(
    'an artist in another script can be the same: an Asian name needs a closer length',
    () async {
      final japanese = [record('紙の船の歌', '田中花子'), record('紙の船の歌', '田中花子', id: 2)];
      expect(await lookUp('紙の船の歌', japanese, durationSec: 203), isFound());
      for (final (title, artist) in [('Hanako Tanaka - 紙の船の歌', ''), ('紙の船の歌', 'Hanako Tanaka')]) {
        expect(await lookUp(title, japanese, artist: artist, durationSec: 201), isFound());
        expect(
          await lookUp(title, japanese, artist: artist, durationSec: 203),
          isA<LrclibNothing>(),
        );
        final alsoByAnother = [
          ...japanese,
          for (var id = 3; id <= 5; id++)
            record('紙の船の歌', '別の楽団', id: id, duration: 260, words: '何も 似て いない'),
        ];
        expect(
          await lookUp(title, alsoByAnother, artist: artist),
          isA<LrclibNothing>(),
          reason: 'two songs of that name',
        );
      }
      expect(await lookUp('紙の船の歌', japanese, artist: '別の楽団'), isA<LrclibNothing>());
    },
  );

  test('a film song: its own album beats a cover named after the film', () async {
    final records = [
      record('Paper Boats (From "Harbour Nights")', 'Cover Singer', words: 'english words'),
      record('Paper Boats', 'Velvet Comet', id: 2, album: 'Harbour Nights OST', duration: 202),
    ];
    final result = await lookUp('Harbour Nights Ending Paper Boats', records);
    expect((result as LrclibFound).record.id, 2);
  });

  test('two spellings as "One - Other" in a record, and a version named in the title', () async {
    final both = record('紙の船の歌 - Paper Boats', 'Velvet Comet', album: 'Harbour Nights');
    expect(await lookUp('紙の船の歌', [both]), isFound());
    final japanese = record('Boats (Japanese Version)', 'Velvet Comet');
    expect(await lookUp('Boats [Japanese ver]', [japanese]), isFound());
    expect(await lookUp('Boats', [japanese]), isA<LrclibNothing>());
  });

  test('a song in the brackets behind its singer', () async {
    final song = record('PAPER BOATS', 'Velvet Comet');
    expect(await lookUp('【すごい】Velvet Comet [PAPER BOATS]', [song]), isFound());
    final queries = [for (final request in http.requests) request.uri.queryParameters['q']];
    expect(queries.length, lessThanOrEqualTo(config.lrclib.maxRequestsPerLookup));
  });

  test('an instrumental of the same length beats a sung version of another length', () async {
    final records = [
      record('Paper Boats', 'Velvet Comet', album: 'Harbour Nights OST', duration: 250),
      record('Paper Boats', 'Orchestra', id: 2, album: 'Harbour Nights OST', instrumental: true),
    ];
    final result = await lookUp('Harbour Nights OST - Paper Boats', records);
    expect((result as LrclibNothing).isInstrumental, isTrue);
  });

  test('no search is ever empty', () async {
    for (final title in ['Harbour Nights OP', 'Anime OST', 'Official Video', '(Film OST)']) {
      await lookUp(title, []);
      for (final request in http.requests) {
        expect(request.uri.queryParameters.values, isNot(contains('')), reason: title);
      }
    }
  });

  test(
    'a length too far off keeps the words only, then nothing; an unknown one the words',
    () async {
      const title = 'Velvet Comet - Paper Boats (Official Video)';
      final limit = config.titles.maxDurationDifferenceSec;
      LrclibLookup? found = await lookUp(title, [
        record('Paper Boats', 'Velvet Comet'),
      ], durationSec: 203);
      expect(found, isFound());
      found = await lookUp(title, [
        record('Paper Boats', 'Velvet Comet'),
      ], durationSec: 200 + limit);
      expect(found, isFound(timesFit: false));
      found = await lookUp(title, [
        record('Paper Boats', 'Velvet Comet'),
      ], durationSec: 201 + limit);
      expect(found, isA<LrclibNothing>());
      found = await lookUp(title, [record('Paper Boats', 'Velvet Comet', duration: null)]);
      expect(found, isFound(timesFit: false));
    },
  );
}
