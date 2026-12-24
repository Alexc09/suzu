import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/lyrics/lrclib_client.dart';
import 'package:music_player/data/lyrics/lyrics_config.dart';
import 'package:music_player/data/lyrics/lyrics_http.dart';
import 'package:music_player/data/lyrics/lyrics_models.dart';
import 'package:music_player/data/logic/search_fold.dart';
import 'package:music_player/data/lyrics/title_parts.dart';

typedef Json = Map<String, Object?>;

var _lastId = 0;

// Every title, artist and lyric below is made up.
Json record(
  String trackName,
  String artistName, {
  String album = '',
  num duration = 200,
  String? words,
  bool instrumental = false,
}) {
  final text = instrumental ? null : words ?? 'words of $trackName by $artistName';
  return {
    'id': ++_lastId,
    'trackName': trackName,
    'artistName': artistName,
    'albumName': album,
    'duration': duration,
    'instrumental': instrumental,
    'plainLyrics': text,
    'syncedLyrics': text == null ? null : '[00:01.00]$text',
  };
}

/// Answers like LRCLIB: a search finds the records that hold every word asked for.
class RecordsHttp implements LyricsHttp {
  RecordsHttp(this.records);

  final List<Json> records;
  final List<Uri> requests = [];

  @override
  Future<LyricsHttpResponse> get(
    Uri uri, {
    required Map<String, String> headers,
    required Duration timeout,
  }) async {
    requests.add(uri);
    if (uri.path.endsWith('get')) return const LyricsHttpResponse(statusCode: 404, body: '{}');
    final query = uri.queryParameters;
    bool holds(Json record, List<String> fields, String? words) {
      final text = fields.map((field) => foldForMatching('${record[field]}').text).join(' ');
      final held = text.split(' ');
      return words == null || foldForMatching(words).text.split(' ').every(held.contains);
    }

    return LyricsHttpResponse(
      statusCode: 200,
      body: jsonEncode([
        for (final record in records)
          if (holds(record, ['trackName'], query['track_name']) &&
              holds(record, ['artistName'], query['artist_name']) &&
              holds(record, ['trackName', 'artistName', 'albumName'], query['q']))
            record,
      ]),
    );
  }

  @override
  void close() {}
}

void main() {
  // The word lists the app ships.
  final config = LyricsConfig.parse(File(LyricsConfig.assetPath).readAsStringSync()).config;
  late RecordsHttp http;

  Future<LrclibLookup> lookUp(
    String title,
    List<Json> records, {
    String artist = '',
    String album = '',
    String folder = 'Somewhere',
    num durationSec = 200,
  }) {
    http = RecordsHttp(records);
    return LrclibClient(
      http,
      config: config.lrclib,
      titles: config.titles,
      clock: () => DateTime(2026, 12, 20),
      sleep: (_) async {},
    ).lookUp(
      LyricsTrack(
        songId: 1,
        mediaStoreId: 1,
        path: '/storage/emulated/0/Music/$folder/x.mp3',
        title: title,
        artist: artist,
        album: album,
        durationMs: (durationSec * 1000).round(),
      ),
      isAllowed: () async => true,
    );
  }

  /// Found [wanted].
  Matcher finds(Json wanted) =>
      isA<LrclibFound>().having((found) => found.record.id, 'record', wanted['id']);
  final findsNothing = isA<LrclibNothing>().having(
    (nothing) => nothing.isInstrumental,
    'isInstrumental',
    isFalse,
  );

  group('the album or folder', () {
    test('never makes a song of another artist than the tag\'s right', () async {
      for (final album in ['Harbour Nights', 'Greatest Hits']) {
        final other = record('Lantern', 'Velvet Comet', album: album);
        expect(
          await lookUp('Lantern', [other], artist: 'Garage Neighbours', album: album),
          findsNothing,
          reason: album,
        );
        expect(
          await lookUp(
            'Lantern (From "Harbour Nights")',
            [other],
            artist: 'Garage Neighbours',
            album: album,
          ),
          findsNothing,
          reason: album,
        );
      }
    });

    test('says nothing with general words, years and numbers', () {
      for (final folder in [
        'Greatest Hits',
        'Best of',
        'The Best Of Vol. 2',
        'Disc 1',
        'CD2',
        'Hits',
        'Love',
        'Party',
        'Christmas',
        'Various Artists',
        'New Folder',
        'New Folder (2)',
        'WhatsApp Audio',
        '2020',
        'Now 85',
        'Summer 2019',
        'Unknown Album',
      ]) {
        expect(folderKey(folder, config.titles), isNull, reason: folder);
      }
      expect(folderKey('Harbour Nights', config.titles), 'harbour nights');
    });

    test('is not enough when two songs fit, or when it is only named after the song', () async {
      final two = [
        record('Lantern', 'Velvet Comet', album: 'Harbour Nights', words: 'river boats'),
        record('Lantern', 'Quiet Street', album: 'Harbour Nights', words: 'nothing alike here'),
      ];
      expect(await lookUp('Lantern', two, album: 'Harbour Nights'), findsNothing);
      final single = record('Lantern', 'Velvet Comet', album: 'Lantern');
      expect(await lookUp('Lantern', [single], artist: '町内バンド', album: 'Lantern'), findsNothing);
    });

    test('is not sent when it is the folder, only a real album tag', () async {
      final fromFilm = record('Lantern', 'Velvet Comet', album: 'Harbour Nights');
      expect(
        await lookUp('Lantern', [fromFilm], album: 'Harbour Nights', folder: 'Harbour Nights'),
        finds(fromFilm),
        reason: 'the folder still helps to judge the answers',
      );
      await lookUp('Lantern', [], artist: 'Velvet Comet', album: 'Wedding', folder: 'Wedding');
      expect(
        http.requests.map((uri) => '$uri'.toLowerCase()),
        everyElement(isNot(contains('wedding'))),
      );
      await lookUp('Lantern', [], artist: 'Velvet Comet', album: 'Harbour Nights');
      expect(http.requests.first.queryParameters['album_name'], 'Harbour Nights');
    });
  });

  group('"by" in a name', () {
    test('is a byline only when the artist tag says so', () async {
      final song = record('Kite by Kite', 'Velvet Comet');
      final others = [for (var i = 0; i < 5; i++) record('Kite', 'Kite')];
      for (final title in ['Kite by Kite (Pub Session)', 'Kite by Kite (Remastered 2015)']) {
        expect(
          await lookUp(title, [...others, song], artist: 'Velvet Comet'),
          finds(song),
          reason: title,
        );
        expect(await lookUp(title, others, artist: 'Velvet Comet'), findsNothing, reason: title);
      }
      final plain = record('Lantern', 'Velvet Comet');
      expect(
        await lookUp('Lantern by Velvet Comet', [plain], artist: 'Velvet Comet'),
        finds(plain),
      );
    });

    test('without a tag the whole name is tried first', () async {
      final song = record('Kite by Kite', 'Velvet Comet');
      expect(await lookUp('Kite by Kite', [record('Kite', 'Kite'), song]), finds(song));
      expect(await lookUp('Kite by Kite', [record('Kite', 'Kite')]), findsNothing);
      final whole = record('Lantern by Candlelight', 'Velvet Comet', duration: 260);
      final part = record('Lantern', 'Candlelight');
      expect(await lookUp('Lantern by Candlelight', [part, whole]), findsNothing);
    });
  });

  test('a song in Japanese quotes inside a sentence is asked for by its name', () async {
    final song = record('紙の船の歌', 'Velvet Comet feat. 町内楽団');
    const title = '町内楽団の新しい歌が登場！『紙の船の歌』 Harbour Liveもう見た？';
    expect(await lookUp(title, [song]), finds(song));
    expect(http.requests, hasLength(2));
    expect(await lookUp(title, [record('紙の船の歌', '別の楽団')]), findsNothing);
    expect(await lookUp(title, [record('紙の船', '町内楽団')]), findsNothing);
  });

  test('a track number in the middle stands between the album and the song', () async {
    final song = record('Lantern', 'Velvet Comet', album: 'Quiet Streets');
    const title = 'Velvet Comet / 벨벳 - 2집 Quiet Streets 04. Lantern (Official Music)';
    expect(await lookUp(title, [song]), finds(song));
    expect(await lookUp('Velvet Comet - Quiet Streets 12. Lantern', [song]), finds(song));
    for (final other in [
      record('Lantern', 'Other Band'),
      record('Lantern Nights', 'Velvet Comet', album: 'Quiet Streets'),
      record('Quiet Streets', 'Velvet Comet'),
    ]) {
      expect(await lookUp(title, [other]), findsNothing, reason: '${other['trackName']}');
    }
    final whole = record('Route 66. Lantern', 'Velvet Comet');
    expect(await lookUp('Velvet Comet - Route 66. Lantern', [song, whole]), finds(whole));
    for (final uncut in ['Symphony No 5. Lantern', 'Harbour 3.0 Lantern']) {
      expect(await lookUp('Velvet Comet - $uncut', [song]), findsNothing, reason: uncut);
    }
  });

  test('the subtitle of an OVA finds its songs, however the series is spelled', () async {
    const title = 'NightHarbour OVA Paper Moon SoundTrack - Lantern';
    final song = record('Lantern', 'Velvet Comet', album: 'Night:Harbour - Paper Moon');
    expect(await lookUp(title, [song]), finds(song));
    await lookUp(title, []);
    expect(http.requests.map((uri) => uri.queryParameters['q']), contains('Lantern paper moon'));
    for (final other in [
      record('Lantern', 'Velvet Comet', album: 'Night:Harbour'),
      record('Lantern', 'Velvet Comet', album: 'Paper Boats'),
      record('Lantern Nights', 'Velvet Comet', album: 'Night:Harbour - Paper Moon'),
    ]) {
      expect(await lookUp(title, [other]), findsNothing, reason: '$other');
    }
    expect(await lookUp(title, [song], artist: 'Garage Neighbours'), findsNothing);
  });

  test('a nearly equal name is another song', () async {
    for (final (title, other) in [
      ('Glass Harbour Part I', 'Glass Harbour Part II'),
      ('Glass Harbour Side A', 'Glass Harbour Side B'),
      ('Glass Harbour Part One', 'Glass Harbour Part Two'),
      ('Glass Harbour Nights', 'Glass Harbour Lights'),
    ]) {
      final records = [record(other, 'Velvet Comet', duration: 212)];
      expect(
        await lookUp('Velvet Comet - $title', records, durationSec: 212),
        findsNothing,
        reason: title,
      );
      final right = record(title, 'Velvet Comet', duration: 230);
      expect(
        await lookUp('Velvet Comet - $title', [...records, right], durationSec: 212),
        finds(right),
        reason: title,
      );
    }
  });

  group('a song without singing', () {
    test('"Karaoke" counts in brackets and after a dash only', () async {
      for (final title in ['Karaoke', 'Karaoke Lantern', 'カラオケの夜']) {
        final song = record(title, 'Velvet Comet');
        expect(await lookUp(title, [song], artist: 'Velvet Comet'), finds(song), reason: title);
      }
      final sung = record('Lantern', 'Velvet Comet');
      for (final title in ['Lantern (Karaoke)', 'Lantern - Karaoke Version', 'Lantern [カラオケ]']) {
        expect(await lookUp(title, [sung], artist: 'Velvet Comet'), findsNothing, reason: title);
      }
    });

    test('an instrumental found by name alone does not end the search', () async {
      const title = '紙の船の歌 (Paper Lantern)';
      final instrumental = record('紙の船の歌', 'Piano Pete', instrumental: true);
      final sung = record('Paper Lantern', 'Harbour Choir');
      expect(await lookUp(title, [instrumental, sung]), finds(sung));
      final result = await lookUp(title, [instrumental]);
      expect((result as LrclibNothing).isInstrumental, isTrue);
    });

    test('an instrumental that is one of two songs of that name sets no label', () async {
      final half = [
        record('Paper Lantern', 'Piano Pete', instrumental: true),
        record('Paper Lantern', 'Harbour Choir', duration: 260),
      ];
      expect(await lookUp('Paper Lantern', half), findsNothing);
    });

    test('two different songs of one name: the length alone does not choose', () async {
      final two = [
        record('Paper Lantern', 'Velvet Comet', words: 'river boats'),
        record('Paper Lantern', 'Other Band', words: 'nothing alike here', duration: 260),
      ];
      expect(await lookUp('Paper Lantern', two), findsNothing);
    });
  });

  group('"Ending", "Movie" and "Anime" inside a name', () {
    test('do not cut it when a record has the whole name', () async {
      final part = record('Lantern', 'Velvet Comet', album: 'Quietly Yours');
      for (final title in ['Quietly Ending Lantern', 'Quietly Movie Lantern']) {
        final whole = record(title, 'Harbour Choir');
        expect(await lookUp(title, [part, whole]), finds(whole), reason: title);
        final other = record(title, 'Harbour Choir', duration: 300);
        expect(await lookUp(title, [part, other]), findsNothing, reason: title);
      }
    });

    test('need a longer film name, and no other artist in the tag', () async {
      final short = record('Lantern', 'Velvet Comet', album: 'Quiet Enough');
      expect(await lookUp('Quiet Ending Lantern', [short]), findsNothing);
      final film = record('Lantern', 'Velvet Comet', album: 'Harbour Nights');
      const title = 'Harbour Nights Ending Lantern';
      expect(await lookUp(title, [film]), finds(film));
      expect(await lookUp(title, [film], artist: 'Garage Neighbours'), findsNothing);
    });
  });

  test('an artist tag in another script: a Latin name needs the album', () async {
    final namesakes = [
      for (var i = 0; i < 3; i++) record('Paper Lantern', 'Velvet Comet', album: 'Gifts'),
    ];
    expect(await lookUp('Paper Lantern', namesakes, artist: '町内バンド', album: '夏'), findsNothing);
    expect(
      await lookUp('Paper Lantern', namesakes, artist: '町内バンド', album: 'Gifts'),
      isA<LrclibFound>(),
    );
  });

  group('of several records of one song', () {
    test('the one in the original script is taken', () async {
      final romanised = record('紙の船', 'Velvet Comet', duration: 200, words: 'kami no fune kawa');
      final original = record('紙の船', 'Velvet Comet', duration: 200.9, words: '紙の船 川を');
      final records = [romanised, original];
      expect(await lookUp('Velvet Comet - 紙の船', records), finds(original));
      expect(await lookUp('紙の船', records, artist: 'Velvet Comet'), finds(original));
    });

    test('the one without a version in its name is taken', () async {
      final piano = record('Lantern (Piano ver)', 'Velvet Comet', duration: 200);
      final plain = record('Lantern', 'Velvet Comet', duration: 200.8);
      expect(await lookUp('Velvet Comet - Lantern', [piano, plain]), finds(plain));
    });
  });

  test('"Vo" is a word and "vo." a guest', () async {
    final vo = record('Vo Cau Lantern', 'Velvet Comet');
    expect(await lookUp('Velvet Comet - Vo Cau Lantern', [vo]), finds(vo));
    final song = record('Lantern', 'Velvet Comet');
    expect(await lookUp('Velvet Comet - Lantern vo. Hanako', [song]), finds(song));
  });

  test('a song can be called "Full"', () async {
    final full = record('Full', 'Velvet Comet');
    expect(await lookUp('Velvet Comet - Full', [full]), finds(full));
  });

  test(
    'names and texts of 100,000 brackets do not hold up the search',
    () async {
      final watch = Stopwatch()..start();
      for (final sign in ['[', '(', '<', '【', '（', ' -', "'"]) {
        final long = sign * 100000;
        final hostile = record(long, long, album: long, words: long);
        final song = record('Lantern', 'Velvet Comet');
        expect(await lookUp('Lantern', [hostile, song], artist: 'Velvet Comet'), finds(song));
        await lookUp('Velvet Comet - $long', [hostile], artist: long, album: long);
        await lookUp('$long Velvet Comet', [hostile]);
      }
      // Before the limits, one such text alone took 40 seconds.
      expect(watch.elapsed, lessThan(const Duration(seconds: 10)));
    },
    timeout: const Timeout(Duration(minutes: 1)),
  );

  test('a text that only says who made the song is no lyrics', () async {
    final credits = record(
      'Lantern',
      'Velvet Comet',
      words: 'Artist: Velvet Comet\r\nAlbum: Gifts\r\nTitle: Lantern\r\n',
    );
    expect(await lookUp('Velvet Comet - Lantern', [credits]), findsNothing);
    final withWords = record('Lantern', 'Velvet Comet', words: 'Title: Lantern\nriver boats');
    expect(await lookUp('Velvet Comet - Lantern', [credits, withWords]), finds(withWords));
  });

  group('an artist tag does not make the title check looser:', () {
    /// Looks [title] up once with the artist as a tag, once as "Artist - Title".
    Future<void> expectBoth(String title, List<Json> records, Matcher matcher) async {
      expect(await lookUp(title, records, artist: 'Oto Vale'), matcher, reason: '$title, tag');
      expect(await lookUp('Oto Vale - $title', records), matcher, reason: '$title, no tag');
    }

    Json song(String title, {num duration = 201}) => record(title, 'Oto Vale', duration: duration);

    test('a version in another language is another text', () async {
      for (final title in ['Paper Moon (Japanese Ver.)', 'Paper Moon - Japanese Ver.']) {
        final korean = song('Paper Moon');
        final japanese = song('Paper Moon (Japanese Version)', duration: 203);
        await expectBoth(title, [korean], findsNothing);
        await expectBoth(title, [korean, japanese], finds(japanese));
        await expectBoth('Paper Moon', [japanese], findsNothing);
        await expectBoth('Paper Moon', [japanese, korean], finds(korean));
      }
      final english = song('Paper Moon (English Ver.)', duration: 203);
      final original = song('Paper Moon', duration: 200);
      await expectBoth('Paper Moon (English Ver.)', [original, english], finds(english));
      await expectBoth('Paper Moon (English Ver.)', [original], findsNothing);
    });

    test('a title inside a longer one is another song', () async {
      for (final other in ['Coming Home', 'Home Again', 'Home, Sweet Home']) {
        await expectBoth('Home', [song(other)], findsNothing);
        await expectBoth(other, [song('Home')], findsNothing);
      }
      final home = song('Home', duration: 203);
      await expectBoth('Home', [song('Coming Home', duration: 200), home], finds(home));
    });

    test('a part number makes another song, however it is written', () async {
      for (final title in [
        'Night Drive (Pt. 2)',
        'Night Drive, Part 2',
        'Night Drive [Part II]',
        'Night Drive - Pt. 2',
        'Night Drive (Live) (Part Two)',
      ]) {
        for (final wrong in [
          'Night Drive',
          'Night Drive (Pt. 1)',
          'Night Drive Part I',
          'Night Drive, Pt. 3',
        ]) {
          await expectBoth(title, [song(wrong)], findsNothing);
          await expectBoth(wrong, [song(title)], findsNothing);
        }
        final right = song(title, duration: 203);
        await expectBoth(title, [song('Night Drive'), right], finds(right));
      }
      for (final same in ['Night Drive (Pt. 2)', 'Night Drive, Part 2', 'Night Drive [Part II]']) {
        for (final title in ['Night Drive (Part 2)', 'Night Drive (Pt. II)']) {
          final right = song(same);
          await expectBoth(title, [right], finds(right));
        }
      }
      final dashed = song('Night Drive - Pt. 2');
      expect(await lookUp('Night Drive (Part 2)', [dashed], artist: 'Oto Vale'), finds(dashed));
    });

    test('a part number behind a name in two scripts, and as the whole name', () async {
      await expectBoth('夜のドライブ Pt. 2', [song('夜のドライブ')], findsNothing);
      await expectBoth('夜のドライブ (Pt. 2)', [song('Pt. 2')], findsNothing);
      final both = song('夜のドライブ Night Drive Pt. 2');
      await expectBoth('夜のドライブ (Pt. 2)', [both], finds(both));
      final part = song('Part II');
      await expectBoth('Part II', [part], finds(part));
      final love = song('The Part I Love');
      await expectBoth('The Part I Love', [love], finds(love));
    });

    test('a part number of the film is not one of the song', () async {
      final fromSeries = record('Lantern', 'Oto Vale', album: 'Harbour Nights Part 4 OST');
      for (final title in [
        'Harbour Nights OST Part 4 - Lantern',
        'Lantern (Harbour Nights OST Part 4)',
        'Lantern (From "Harbour Nights Part 4")',
      ]) {
        expect(await lookUp(title, [fromSeries], artist: 'Oto Vale'), finds(fromSeries), reason: title);
        expect(await lookUp(title, [fromSeries]), finds(fromSeries), reason: title);
      }
    });

    test('additions that change no words are still the same song', () async {
      for (final written in [
        'Night Drive (2011 Remaster)',
        'Night Drive - Remastered 2011',
        'Night Drive (Live)',
        'Night Drive - Live',
        'Night Drive - Single Version',
        'Night Drive (feat. Hanako)',
        'Night Drive ft. Hanako',
        'Night Drive (Single Version)',
        'Night Drive (Kiro Remix)',
        'Night Drive (Acoustic)',
        'Night Drive (夜のドライブ)',
        'NIGHT-DRIVE',
        'Night Drive (1)',
      ]) {
        // A search with "remastered" or "live" as a word of its own does not reach the plain record.
        if (!written.contains(' - ')) {
          await expectBoth(written, [song('Night Drive')], isA<LrclibFound>());
        }
        await expectBoth('Night Drive', [song(written)], isA<LrclibFound>());
      }
      final japanese = song('夜のドライブ - Yoru no Drive');
      await expectBoth('Yoru no Drive (夜のドライブ)', [japanese], finds(japanese));
      final version = song('Paper Moon -Japanese ver.- (Remastered)');
      await expectBoth('Paper Moon (Japanese Version)', [version], finds(version));
    });

    test('a title that is itself in brackets', () async {
      final intro = song('(Intro)');
      final plain = song('Intro');
      for (final title in ['(Intro)', '[Intro]', 'Intro']) {
        expect(await lookUp(title, [intro], artist: 'Oto Vale'), finds(intro), reason: title);
        expect(await lookUp(title, [plain], artist: 'Oto Vale'), finds(plain), reason: title);
        expect(await lookUp(title, [song('Home (Outro)')], artist: 'Oto Vale'), findsNothing);
      }
    });

    test('an artist tag with guests or several artists, and an artist inside another name', () async {
      final home = song('Home');
      for (final artist in ['Oto Vale feat. Mira K', 'Oto Vale, Mira K', 'Mira K & Oto Vale']) {
        expect(await lookUp('Home', [home], artist: artist), finds(home), reason: artist);
        expect(await lookUp('Home', [song('Coming Home')], artist: artist), findsNothing);
      }
      // "Oto" may be a short form of "Oto Vale", but the artist's own record is first.
      expect(await lookUp('Home', [home], artist: 'Oto'), finds(home));
      final own = record('Home', 'Oto');
      expect(await lookUp('Home', [home, own], artist: 'Oto'), finds(own));
      expect(await lookUp('Home', [record('Home', 'Otonal')], artist: 'Oto'), findsNothing);
    });

    test('a synced record with an addition still beats a plain one without', () async {
      final unsynced = {...song('Night Drive'), 'syncedLyrics': null};
      final synced = song('Night Drive - Remastered 2011');
      expect(await lookUp('Night Drive', [unsynced, synced], artist: 'Oto Vale'), finds(synced));
    });
  });
}
