import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/settings/backup/backup_file_picker.dart';
import 'package:music_player/platform/bridge/bridge.g.dart' as pg;
import 'package:music_player/platform/fake_file_picker_service.dart';
import 'package:music_player/platform/fake_full_backup_service.dart';
import 'package:music_player/platform/fake_song_restore_service.dart';
import 'package:music_player/platform/full_backup_service.dart';
import 'package:music_player/platform/pigeon_song_restore_service.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/platform/song_restore_service.dart';

const _limits = SongRestoreLimits(
  zip: FullBackupLimits(maxFiles: 1, maxListBytes: 2, maxNamePartBytes: 3, maxNameParts: 4),
  maxMusicListBytes: 5,
  maxBackupBytes: 6,
  maxAnalysisBytes: 7,
  maxEmbeddingsBytes: 8,
  maxChordsBytes: 9,
);

/// Answers like Kotlin's SongRestoreBridge.
class _Host extends pg.SongRestoreHostApi {
  pg.SongRestoreLimitsData? limits;
  pg.SongRestoreRequestData? request;
  pg.OpenedBackupData? opened;
  pg.SongRestoreStateData? now;
  PlatformException? error;
  List<pg.PlacedSongData> songs = [];

  @override
  Future<pg.OpenedBackupData> openBackup(String uri, pg.SongRestoreLimitsData limits) async {
    if (error case final error?) throw error;
    this.limits = limits;
    return opened!;
  }

  @override
  Future<bool> startRestore(pg.SongRestoreRequestData request) async {
    this.request = request;
    return true;
  }

  @override
  Future<pg.SongRestoreStateData?> restoreState() async => now;

  @override
  Future<void> forgetRestoreEnd() async => now = null;

  @override
  Future<List<pg.PlacedSongData>> placedSongs(String id, int index) async => songs;
}

pg.SongRestoreStateData _end(pg.SongRestoreEndData? end) => pg.SongRestoreStateData(
  end: end,
  songsDone: end == null ? 2 : null,
  songCount: end == null ? 5 : null,
  percent: end == null ? 40 : null,
  addedSongs: end == null ? null : 3,
  neededBytes: 100,
  freeBytes: 50,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('the bridge', () {
    late _Host host;
    late PigeonSongRestoreService service;
    setUp(() {
      host = _Host();
      service = PigeonSongRestoreService(hostApi: host);
    });
    tearDown(() => service.dispose());

    test('hands on every limit and count, in its own field', () async {
      host.opened = pg.OpenedBackupData(
        kind: pg.OpenedBackupKind.full,
        smallZipPath: '/cache/small.zip',
        counts: pg.SongRestoreCountsData(
          toAdd: 1,
          hereAlready: 2,
          inTheWay: 3,
          twins: 4,
          notRestorable: 5,
          toOtherFolder: 6,
          songBytes: 7,
          neededBytes: 8,
          freeBytes: 9,
          hasRoom: false,
        ),
        damagedFiles: ['chords.json'],
        neverInBackup: 10,
      );
      final full = await service.open('content://a', _limits) as PickedFullBackup;
      final c = full.counts;
      expect(
        [c.toAdd, c.hereAlready, c.inTheWay, c.twins, c.notRestorable, c.toOtherFolder],
        [1, 2, 3, 4, 5, 6],
      );
      expect([c.songBytes, c.neededBytes, c.freeBytes, c.hasRoom], [7, 8, 9, false]);
      expect(full.damagedFiles, ['chords.json']);
      expect(full.neverInBackup, 10);

      await service.start(
        address: 'content://a',
        smallZipPath: full.smallZipPath,
        songCount: c.toAdd,
        limits: _limits,
      );
      expect(host.request!.uri, 'content://a');
      expect((host.request!.smallZipPath, host.request!.songCount), ('/cache/small.zip', 1));
      for (final limits in [host.limits!, host.request!.limits]) {
        expect(
          [
            limits.zip.maxEntries,
            limits.zip.maxListBytes,
            limits.zip.maxNamePartBytes,
            limits.zip.maxNameParts,
            limits.maxMusicListBytes,
            limits.maxBackupBytes,
            limits.maxAnalysisBytes,
            limits.maxEmbeddingsBytes,
            limits.maxChordsBytes,
          ],
          [1, 2, 3, 4, 5, 6, 7, 8, 9],
        );
      }
    });

    test('every other kind of file has its own answer', () async {
      for (final kind in pg.OpenedBackupKind.values.where((k) => k != pg.OpenedBackupKind.full)) {
        host.opened = pg.OpenedBackupData(
          kind: kind,
          smallZipPath: null,
          counts: null,
          damagedFiles: [],
          neverInBackup: 0,
        );
        final content = await service.open('content://a', _limits) as PickedWithoutSongs;
        expect(content.kind.name, kind.name);
      }
    });

    test('its error is a SongRestoreException, any other one stays as it is', () async {
      host.error = PlatformException(code: 'song-restore', message: 'gone');
      await expectLater(
        service.open('content://a', _limits),
        throwsA(isA<SongRestoreException>().having((e) => e.message, 'message', 'gone')),
      );
      host.error = PlatformException(code: 'other');
      await expectLater(service.open('content://a', _limits), throwsA(isA<PlatformException>()));
    });

    test('tells every state, and nothing any more after the end was seen', () async {
      host.now = _end(null);
      final states = <SongRestoreState?>[];
      final listening = service.states.listen(states.add);
      addTearDown(listening.cancel);
      await pumpEventQueue();
      for (final end in pg.SongRestoreEndData.values) {
        service.onSongRestoreChanged(_end(end));
      }
      await service.forgetEnd();
      await pumpEventQueue();
      expect(states, [
        isA<SongRestoreRunning>().having((s) => (s.songsDone, s.songCount, s.percent), 'progress', (
          2,
          5,
          40,
        )),
        isA<SongRestoreSongsBack>().having((s) => s.addedSongs, 'added', 3),
        isA<SongRestoreNoRoom>().having((s) => (s.neededBytes, s.freeBytes), 'bytes', (100, 50)),
        isA<SongRestoreFileGone>(),
        isA<SongRestoreStopped>(),
        isA<SongRestoreCutOff>(),
        isA<SongRestoreFailed>(),
        isNull,
      ]);
    });

    test('a song is placed, or left out with its reason', () async {
      host.songs = [
        pg.PlacedSongData(path: '/a', pathHere: '/b', isNew: true),
        for (final reason in pg.SongLeftOutReason.values)
          pg.PlacedSongData(path: '/c', isNew: false, reason: reason, fileInTheWay: '/d'),
      ];
      final [placed, ...leftOut] = await service.placedSongs('id', 0);
      placed as PlacedSong;
      expect((placed.path, placed.pathHere, placed.isNew), ('/a', '/b', true));
      expect(
        [for (final song in leftOut.cast<LeftOutSong>()) song.reason.name],
        [for (final reason in pg.SongLeftOutReason.values) reason.name],
      );
      expect((leftOut.first as LeftOutSong).fileInTheWay, '/d');
    });
  });

  test('only Android has it', () async {
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final service = container.read(songRestoreServiceProvider);
    expect(service.isAvailable, isFalse);
    expect(await service.states.first, isNull);
    expect(await service.unfinished(), isNull);
  });

  group('the fake has the real limits', () {
    late Directory folder;
    late FakeFullBackupService backups;
    late FakeSongRestoreService songs;
    setUp(() {
      folder = Directory.systemTemp.createTempSync('song-restore-');
      addTearDown(() => folder.deleteSync(recursive: true));
      backups = FakeFullBackupService();
      songs = FakeSongRestoreService(cache: folder, kept: folder, backups: backups);
    });

    String smallZip(String name) =>
        (File('${folder.path}/$name')..writeAsBytesSync(Uint8List(3))).path;
    Future<bool> start(String path) =>
        songs.start(address: 'content://a', smallZipPath: path, songCount: 2, limits: _limits);
    Future<bool> backUp() => backups.start(
      FullBackupRequest(
        smallZipPath: smallZip('backup'),
        treeUri: 'content://x/tree/y',
        songs: const [],
        songBytes: 0,
        limits: _limits.zip,
        maxMusicListBytes: 5,
      ),
    );

    test('a backup and a restore never run together', () async {
      final path = smallZip('small');
      expect(await backUp(), isTrue);
      expect(await start(path), isFalse);
      expect(File(path).existsSync(), isTrue);
      await backups.stop();
      expect(await start(path), isTrue);
      expect(File(path).existsSync(), isFalse);
      expect(await backUp(), isFalse);
      expect(await start(smallZip('other')), isFalse);
    });

    test('the end stays until it was seen, the unfinished restore until it is forgotten', () async {
      await start(smallZip('small'));
      songs.songsBack([
        for (var i = 0; i < 1001; i++) PlacedSong(path: '/$i', pathHere: '/$i', isNew: i.isEven),
      ]);
      expect(await songs.states.first, isA<SongRestoreSongsBack>());
      await songs.forgetEnd();
      expect(await songs.states.first, isNull);
      final first = (await songs.unfinished())!;
      expect((first.pieceCount, first.added, first.hereAlready), (3, 501, 500));
      expect(await songs.placedSongs(first.id, 0), hasLength(500));
      expect((await songs.placedSongs(first.id, 2)).single.path, '/1000');
      await expectLater(songs.placedSongs(first.id, 3), throwsA(isA<SongRestoreException>()));

      // A later one that was stopped does not replace it.
      await start(smallZip('second'));
      await songs.stop();
      expect((await songs.unfinished())!.id, first.id);
      await songs.forgetUnfinished('another');
      expect(File((await songs.unfinished())!.smallZipPath).existsSync(), isTrue);
      await songs.forgetUnfinished(first.id);
      expect(await songs.unfinished(), isNull);
      expect(File(first.smallZipPath).existsSync(), isFalse);
    });
  });

  test('a picked backup comes with its address, also when it is too big to copy', () async {
    final folder = Directory.systemTemp.createTempSync('song-restore-');
    addTearDown(() => folder.deleteSync(recursive: true));
    final files = FakeFilePickerService()
      ..picks.addAll([
        for (final size in [3, 30])
          FakePickedFile(
            name: 'a.zip',
            address: 'content://a/$size',
            bytes: Uint8List(size),
            folder: folder,
          ),
      ]);
    final picker = SystemBackupFilePicker(files);
    final small = (await picker.pick())!;
    expect(folder.listSync(), isEmpty, reason: 'nothing is copied before it is asked for');
    final copyPath = await small.copy(maxBytes: 10);
    expect((small.address, File(copyPath!).lengthSync()), ('content://a/3', 3));
    final large = (await picker.pick())!;
    expect(large.address, 'content://a/30');
    expect(await large.copy(maxBytes: 10), isNull);
    expect(await picker.pick(), isNull);
  });
}
