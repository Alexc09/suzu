import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/playlist_import/playlist_import_result.dart';
import 'package:music_player/data/playlist_import/playlist_importer.dart';
import 'package:music_player/data/repositories/playlist_repository.dart';

import '../test_kit.dart';

void main() {
  late AppDatabase db;
  late PlaylistRepository playlists;
  late PlaylistImporter importer;
  late List<int> songIds;

  setUp(() async {
    db = inMemoryDatabase();
    playlists = PlaylistRepository(db, FixedClock(DateTime(2026, 12, 1)).asClock);
    importer = PlaylistImporter(db, playlists, durationToleranceSeconds: 2);
    songIds = await seedSongs(db, [
      scannedSong(1, fileName: 'Paper Lanterns.mp3'),
      scannedSong(2, fileName: 'Glass River.mp3'),
      scannedSong(3, fileName: 'Gone Song.mp3'),
    ]);
    await (db.update(
      db.songs,
    )..where((s) => s.id.equals(songIds[2]))).write(const SongsCompanion(isMissing: Value(true)));
  });

  tearDown(() => db.close());

  String numbered(String base, List<String> taken) {
    final lower = {for (final name in taken) name.toLowerCase()};
    if (!lower.contains(base.toLowerCase())) return base;
    for (var n = 2; ; n++) {
      if (!lower.contains('$base $n'.toLowerCase())) return '$base $n';
    }
  }

  Future<PlaylistImportResult> importText(String fileName, String text) => importer.importFile(
    fileName: fileName,
    readBytes: () async => utf8.encode(text),
    uniqueName: numbered,
    fallbackName: 'Playlist',
  );

  const file =
      '#EXTM3U\n'
      '#EXTINF:200,Made-Up Band - Glass River\n'
      '../Test/Glass River.mp3\n'
      '#EXTINF:200,Nobody - Not Here\n'
      '../Test/Not Here.mp3\n'
      '/storage/emulated/0/Music/Test/Paper Lanterns.mp3\n'
      'Glass River.mp3\n'
      'Gone Song.mp3\n';

  test('makes a playlist of the songs found, in file order, and lists the rest', () async {
    final result = await importText('Night drive.m3u8', file) as PlaylistImportDone;
    expect(result.playlistName, 'Night drive');
    expect(result.wasRenamed, isFalse);
    expect(result.lineCount, 5);
    expect(result.foundCount, 3);
    expect(result.songCount, 3, reason: 'Glass River is listed twice');
    expect(result.missing.map((m) => m.displayName), ['Nobody - Not Here', 'Gone Song']);
    final entries = await playlists.entries(result.playlistId);
    expect(entries.map((e) => e.songId), [songIds[1], songIds[0], songIds[1]]);
  });

  test('a name that a smart playlist has gets a number', () async {
    await db.smartPlaylistQueries.insertRow(
      SmartPlaylistsCompanion.insert(
        name: 'Gym',
        rulesJson: '[]',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      ),
    );
    final result = await importText('gym.m3u8', file) as PlaylistImportDone;
    expect(result.playlistName, 'gym 2');
  });

  test('a taken name gets a number', () async {
    await playlists.create('night drive');
    await importText('Night drive.m3u8', file);
    final second = await importText('Night drive.M3U', file) as PlaylistImportDone;
    expect(second.baseName, 'Night drive');
    expect(second.playlistName, 'Night drive 3');
    expect(second.wasRenamed, isTrue);
  });

  test('nothing found makes no playlist', () async {
    final result = await importText('Spare phone.m3u', 'a/Not Here.mp3\nGone Song.mp3\n');
    expect(result, isA<PlaylistImportNothingFound>());
    final nothing = result as PlaylistImportNothingFound;
    expect(nothing.baseName, 'Spare phone');
    expect(nothing.lineCount, 2);
    expect(await playlists.allNames(), isEmpty);
  });

  test('an empty file, a file of tags only, or one that cannot be read is unreadable', () async {
    expect(await importText('Gym mix.m3u8', ''), isA<PlaylistImportUnreadable>());
    expect(await importText('Gym mix.m3u8', '#EXTM3U\n'), isA<PlaylistImportUnreadable>());
    final failed = await importer.importFile(
      fileName: 'Gone.m3u',
      readBytes: () async => throw const FileSystemException('gone'),
      uniqueName: numbered,
      fallbackName: 'Playlist',
    );
    expect((failed as PlaylistImportUnreadable).fileName, 'Gone.m3u');
    expect(await playlists.allNames(), isEmpty);
  });

  test('a file that is no playlist is unreadable', () async {
    for (final text in [
      'Milk, bread and/or rice\nCall Ann at 12.50\nSee you. Bye',
      '{"a": 1}',
      'just words',
    ]) {
      expect(await importText('Notes.m3u', text), isA<PlaylistImportUnreadable>(), reason: text);
    }
    for (var seed = 0; seed < 50; seed++) {
      final random = Random(seed);
      for (final length in [20, 300, 3000]) {
        final result = await importer.importFile(
          fileName: 'Noise.m3u8',
          readBytes: () async => [for (var i = 0; i < length; i++) random.nextInt(256)],
          uniqueName: numbered,
          fallbackName: 'Playlist',
        );
        expect(result, isA<PlaylistImportUnreadable>(), reason: 'seed $seed, $length bytes');
      }
    }
    expect(await playlists.allNames(), isEmpty);
  });

  test('a playlist whose songs are elsewhere is still one', () async {
    for (final line in [
      'Gone Song.mp3',
      r'C:\Music\Gone Song',
      '../Gone/Song.opus',
      'https://radio.example/live',
      '/storage/1A2B-3C4D/Music/Gone Song.flac',
      '#EXTINF:200,Nobody - Gone\nGone Song',
      '노래.m4a',
      'Café – “Déjà vu”.wma',
    ]) {
      expect(await importText('Old.m3u', line), isA<PlaylistImportNothingFound>(), reason: line);
    }
  });

  test('matching runs through the background runner (Isolate.run by default)', () async {
    var runs = 0;
    final counted = PlaylistImporter(
      db,
      playlists,
      durationToleranceSeconds: 2,
      runInBackground: <R>(FutureOr<R> Function() work) async {
        runs++;
        return work();
      },
    );
    await counted.importFile(
      fileName: 'x.m3u',
      readBytes: () async => utf8.encode('Glass River.mp3'),
      uniqueName: numbered,
      fallbackName: 'Playlist',
    );
    expect(runs, 1);
  });

  test('playlistBaseName drops .m3u or .m3u8 in any case', () {
    expect(playlistBaseName('Night drive.M3U8', fallbackName: 'Playlist'), 'Night drive');
    expect(playlistBaseName('a.b.m3u', fallbackName: 'Playlist'), 'a.b');
    expect(playlistBaseName('.m3u8', fallbackName: 'Playlist'), 'Playlist');
    expect(playlistBaseName('list.txt', fallbackName: 'Playlist'), 'list.txt');
  });
}
