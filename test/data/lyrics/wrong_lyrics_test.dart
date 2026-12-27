import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/lyrics/lyrics_cache.dart';
import 'package:music_player/data/lyrics/lyrics_config.dart';
import 'package:music_player/data/lyrics/lyrics_models.dart';
import 'package:music_player/data/lyrics/lyrics_providers.dart';
import 'package:music_player/data/lyrics/lyrics_repository.dart';
import 'package:music_player/data/lyrics/online_lyrics_result.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/platform/fake_song_lyrics_service.dart';

import '../test_kit.dart';
import 'fake_lyrics_http.dart';

// Every title, artist and lyric below is made up.
LyricsTrack song({String title = 'Lanterns'}) => LyricsTrack(
  songId: 5,
  mediaStoreId: 105,
  path: '/storage/emulated/0/Music/Test/lanterns.mp3',
  title: title,
  artist: 'The Made Up Band',
  album: 'Night Market',
  durationMs: 150000,
);

Map<String, Object?> record(int id, String words, {bool isTimed = true, String at = '02'}) => {
  'id': id,
  'trackName': 'Lanterns',
  'artistName': 'The Made Up Band',
  'albumName': 'Night Market',
  'duration': 150,
  'instrumental': false,
  'plainLyrics': words,
  'syncedLyrics': isTimed ? '[00:$at.00]$words' : null,
};

void main() {
  late Directory folder;
  late FakeLyricsHttp http;
  late ProviderContainer container;
  final track = song();

  ProviderContainer newApp() {
    final db = inMemoryDatabase();
    final app = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        lyricsFilesServiceProvider.overrideWithValue(FakeSongLyricsService()),
        lyricsConfigProvider.overrideWith(
          (ref) async => const LyricsConfig(lrclib: LrclibConfig(minGapBetweenRequestsMs: 0)),
        ),
        lyricsHttpProvider.overrideWith((ref) async => http),
        lyricsCacheFolderProvider.overrideWithValue(() async => folder),
        sharedSettingsStoreProvider.overrideWithValue(
          InMemorySettingsStore({'lyrics.onlineLookup': true}),
        ),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 27)),
      ],
    );
    addTearDown(db.close);
    addTearDown(app.dispose);
    return app;
  }

  setUp(() {
    folder = Directory.systemTemp.createTempSync('wrong_lyrics_test');
    http = FakeLyricsHttp();
    container = newApp();
  });
  tearDown(() => folder.deleteSync(recursive: true));

  Future<LyricsRepository> repository() => container.read(lyricsRepositoryProvider.future);

  void exact(Map<String, Object?> found) => http.answer(200, jsonEncode(found));
  void searches(List<Map<String, Object?>> found, {int times = 1}) {
    for (var i = 0; i < times; i++) {
      http.answer(200, jsonEncode(found));
    }
  }

  String wordsOf(OnlineLyricsResult result) => switch ((result as OnlineLyricsFound).lyrics) {
    SyncedLyrics(:final lines) => lines.map((line) => line.text).join('\n'),
    PlainLyrics(:final lines) => lines.join('\n'),
  };

  Future<OnlineLyricsResult> searchAgain([LyricsTrack? of]) async =>
      (await repository()).findOnline(of ?? track, bypassNotFound: true);

  Future<Future<void> Function()> findAndRefuse(Map<String, Object?> found) async {
    exact(found);
    final repo = await repository();
    expect(await searchAgain(), isA<OnlineLyricsFound>());
    return (await repo.refuse(track))!;
  }

  File file() => File('${folder.path}/5.json');

  test('refused lyrics are gone, also for Search, and the song counts as not searched', () async {
    final repo = await repository();
    var ticks = 0;
    repo.savedChanges.listen((_) => ticks++);
    final undo = await findAndRefuse(record(11, 'Wrong words'));
    expect(ticks, 2);
    expect(await repo.lyricsFor(track), isNull);
    // LRCLIB may well have others.
    expect(await repo.savedOnlineResult(track), isNull);
    expect(await repo.storedLinesOf([track]), isEmpty);

    await undo();
    expect(ticks, 3);
    expect(await repo.lyricsFor(track), isA<SyncedLyrics>());
    expect(await repo.storedLinesOf([track]), hasLength(1));
  });

  test('the exact match and the search both pass the refused record over', () async {
    await findAndRefuse(record(11, 'Wrong words'));
    exact(record(11, 'Wrong words'));
    searches([record(11, 'Wrong words'), record(30, 'Right words', isTimed: false)]);
    expect(wordsOf(await searchAgain()), 'Right words');
  });

  test('the same words under another id, with other times, are refused too', () async {
    await findAndRefuse(record(11, 'Wrong words'));
    exact(record(12, 'Wrong, words', at: '09'));
    searches([record(13, 'wrong words', isTimed: false)], times: 3);
    expect(await searchAgain(), const OnlineLyricsNotFound());
  });

  test('a refused record is passed over by its id when its words were changed', () async {
    await findAndRefuse(record(11, 'Wrong words'));
    exact(record(11, 'Wrong words, mended'));
    searches([], times: 3);
    expect(await searchAgain(), const OnlineLyricsNotFound());
  });

  test('refusals add up, and survive a restart, a changed title and remove', () async {
    await findAndRefuse(record(11, 'Wrong words'));
    await findAndRefuse(record(12, 'Other wrong words'));
    await (await container.read(lyricsCacheProvider.future)).remove(track.songId);
    container = newApp();
    final renamed = song(title: 'Lanterns (Live)');
    exact(record(12, 'Other wrong words'));
    searches([record(11, 'Wrong words')], times: 3);
    expect(await searchAgain(renamed), const OnlineLyricsNotFound());

    exact(record(13, 'Right words'));
    expect(wordsOf(await searchAgain(renamed)), 'Right words');
    final cache = await container.read(lyricsCacheProvider.future);
    expect(await cache.refusedOf(track.songId), hasLength(2));
  });

  test('only the newest refusals of a song are kept', () async {
    for (var id = 1; id <= LyricsCache.maxRefusedPerSong + 1; id++) {
      await findAndRefuse(record(id, 'Wrong words $id'));
    }
    final cache = await container.read(lyricsCacheProvider.future);
    final ids = (await cache.refusedOf(track.songId)).map((lyrics) => lyrics.lrclibId).toList();
    expect(ids, [for (var id = 2; id <= LyricsCache.maxRefusedPerSong + 1; id++) id]);
  });

  test('lyrics saved without their LRCLIB id are known by their words', () async {
    exact(record(11, 'Wrong words'));
    await searchAgain();
    final old = (jsonDecode(file().readAsStringSync()) as Map<String, Object?>)..remove('lrclibId');
    file().writeAsStringSync(jsonEncode(old));
    await (await repository()).refuse(track);
    exact(record(11, 'Wrong words'));
    searches([record(12, 'Right words')]);
    expect(wordsOf(await searchAgain()), 'Right words');
  });

  test('Undo forgets only its own refusal', () async {
    await findAndRefuse(record(11, 'Wrong words'));
    final undo = await findAndRefuse(record(12, 'Right after all'));
    await undo();
    expect(wordsOf(await searchAgain()), 'Right after all');
    final cache = await container.read(lyricsCacheProvider.future);
    expect((await cache.refusedOf(track.songId)).single.lrclibId, 11);
  });

  test('Undo while "Search again" runs keeps the lyrics it brought back', () async {
    final undo = await findAndRefuse(record(11, 'Right after all'));
    http.onRequest = () async {
      http.onRequest = null;
      await undo();
    };
    exact(record(12, 'Other words'));
    expect(wordsOf(await searchAgain()), 'Right after all');
    expect(await (await repository()).lyricsFor(track), isNotNull);
  });

  test('a refusal that can not be saved changes nothing', () async {
    exact(record(11, 'Right words'));
    await searchAgain();
    Directory('${file().path}.tmp').createSync(); // Writing fails, as on a full phone.
    final repo = await repository();
    await expectLater(repo.refuse(track), throwsA(isA<FileSystemException>()));
    expect(await repo.lyricsFor(track), isNotNull);
    expect(await repo.storedLinesOf([track]), hasLength(1));
  });

  test(
    'lyrics shown but not saved, as on a full phone, can be refused once there is room',
    () async {
      final blocker = Directory('${file().path}.tmp')..createSync();
      exact(record(11, 'Wrong words'));
      expect(await searchAgain(), isA<OnlineLyricsFound>());
      expect(await (await repository()).lyricsFor(track), isNull);
      blocker.deleteSync();
      final undo = (await (await repository()).refuse(track))!;
      exact(record(11, 'Wrong words'));
      searches([], times: 3);
      expect(await searchAgain(), const OnlineLyricsNotFound());
      await undo();
      expect(await (await repository()).lyricsFor(track), isNotNull);
    },
  );
}
