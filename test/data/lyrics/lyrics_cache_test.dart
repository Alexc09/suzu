import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/lyrics/lyrics_cache.dart';
import 'package:music_player/data/lyrics/lyrics_config.dart';
import 'package:music_player/data/lyrics/lyrics_models.dart';
import 'package:music_player/data/lyrics/online_lyrics_result.dart';

// Every title and lyric below is made up.
LyricsTrack song(int id, {String title = 'Kettle Song', int durationMs = 180000}) => LyricsTrack(
  songId: id,
  mediaStoreId: 100 + id,
  path: '/x/$id.mp3',
  title: title,
  artist: 'Made Up Band',
  album: 'Kitchen',
  durationMs: durationMs,
);

void main() {
  final songs = [song(1), song(2), song(3)];
  late Directory folder;
  late DateTime now;
  late LyricsCache cache;

  LyricsCache makeCache() => LyricsCache(
    folder: () async => Directory('${folder.path}/lyrics'),
    clock: () => now,
    config: const LyricsCacheConfig(notFoundRememberDays: 14),
  );

  setUp(() {
    folder = Directory.systemTemp.createTempSync('lyrics_cache_test');
    now = DateTime(2026, 12, 6);
    cache = makeCache();
  });

  tearDown(() => folder.deleteSync(recursive: true));

  test('found synced and plain lyrics come back, one file per song id', () async {
    await cache.saveFound(song(1), lrclibId: 11, text: '[00:01.00]The kettle sings', isSynced: true);
    await cache.saveFound(song(2), lrclibId: 11, text: 'Steam on the glass', isSynced: false);
    final synced = await cache.read(song(1)) as OnlineLyricsFound;
    expect(synced.lyrics, isA<SyncedLyrics>());
    expect(synced.lyrics.source, LyricsSource.lrclib);
    expect((await cache.read(song(2)) as OnlineLyricsFound).isSynced, isFalse);
    expect(
      Directory('${folder.path}/lyrics').listSync().map((f) => f.uri.pathSegments.last).toSet(),
      {'1.json', '2.json'},
    );
    // A new cache on the same folder (an app restart) reads them too.
    expect(await makeCache().read(song(1)), synced);
  });

  test('a changed title or length misses', () async {
    await cache.saveFound(song(1), lrclibId: 11, text: 'Steam', isSynced: false);
    expect(await cache.read(song(1, title: 'Kettle Song (Edit)')), isNull);
    expect(await cache.read(song(1, durationMs: 190000)), isNull);
  });

  test('"not found" is remembered for 14 days, instrumental kept apart', () async {
    await cache.saveNotFound(song(1), isInstrumental: false);
    await cache.saveNotFound(song(2), isInstrumental: true);
    expect(await cache.read(song(1)), const OnlineLyricsNotFound());
    expect(await cache.read(song(2)), const OnlineLyricsNotFound(isInstrumental: true));
    now = now.add(const Duration(days: 14, hours: 1));
    expect(await cache.read(song(1)), isNull);
  });

  test('a "not found" from an older way of searching is asked again; found lyrics stay', () async {
    void makeOlder(int songId, {int? lookupVersion}) {
      final file = File('${folder.path}/lyrics/$songId.json');
      final entry = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
      entry.remove('lookup');
      file.writeAsStringSync(jsonEncode({...entry, 'lookup': ?lookupVersion}));
    }

    await cache.saveNotFound(song(1), isInstrumental: false);
    await cache.saveFound(song(2), lrclibId: 11, text: 'Steam', isSynced: false);
    makeOlder(1);
    makeOlder(2);
    expect(await cache.read(song(1)), isNull);
    expect(await cache.read(song(2)), isA<OnlineLyricsFound>());
    // Asked once, then remembered again.
    makeOlder(1, lookupVersion: LyricsCache.lookupVersion - 1);
    expect(await cache.read(song(1)), isNull);
    await cache.saveNotFound(song(1), isInstrumental: false);
    expect(await cache.read(song(1)), const OnlineLyricsNotFound());
  });

  test('a damaged file is a miss, not a crash', () async {
    Directory('${folder.path}/lyrics').createSync();
    File('${folder.path}/lyrics/1.json').writeAsStringSync('{broken');
    File('${folder.path}/lyrics/2.json').writeAsStringSync('{"format": 99}');
    expect(await cache.read(song(1)), isNull);
    expect(await cache.read(song(2)), isNull);
    expect(await cache.storedLinesOf(songs), isEmpty);
  });

  test(
    'storedLinesOf lists the stored lines of the songs and follows saves and removals',
    () async {
      expect(await cache.storedLinesOf(songs), isEmpty);
      await cache.saveFound(
        song(2),
        lrclibId: 11,
        text: '[00:01.00]Kettle on\n[00:20.00]\n[00:40.00]Kettle off\n',
        isSynced: true,
      );
      await cache.saveFound(song(1), lrclibId: 11, text: 'Cups\n\nSaucers', isSynced: false);
      await cache.saveNotFound(song(3), isInstrumental: false);
      const expected = [
        StoredLyricLine(songId: 1, text: 'Cups'),
        StoredLyricLine(songId: 1, text: 'Saucers'),
        StoredLyricLine(songId: 2, text: 'Kettle on', startMs: 1000),
        StoredLyricLine(songId: 2, text: 'Kettle off', startMs: 40000),
      ];
      expect(await cache.storedLinesOf(songs), expected);
      expect(await makeCache().storedLinesOf(songs), expected, reason: 'read from the files');

      await cache.remove(2);
      expect(await cache.storedLinesOf(songs), expected.take(2));
      await cache.saveNotFound(song(1), isInstrumental: false);
      expect(await cache.storedLinesOf(songs), isEmpty);
    },
  );

  test('lines found for other tags are left out until the song has those tags again', () async {
    await cache.saveFound(song(1), lrclibId: 11, text: 'Steam', isSynced: false);
    for (final reader in [cache, makeCache()]) {
      expect(await reader.storedLinesOf([song(1, title: 'Edited')]), isEmpty);
      expect(await reader.storedLinesOf([song(2)]), isEmpty);
      expect(await reader.storedLinesOf([song(1)]), hasLength(1));
    }
  });
}
