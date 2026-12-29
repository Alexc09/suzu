import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/platform/bridge/bridge.g.dart' as pg;
import 'package:music_player/platform/fake_full_backup_service.dart';
import 'package:music_player/platform/full_backup_service.dart';
import 'package:music_player/platform/pigeon_full_backup_service.dart';
import 'package:music_player/platform/providers.dart';

const _treeUri = 'content://documents/tree/primary%3ABackups';

/// Answers like Kotlin's FullBackupBridge.
class _Host extends pg.FullBackupHostApi {
  final calls = <String>[];
  pg.FullBackupRequestData? request;
  pg.FullBackupStateData? now;
  PlatformException? startError;

  @override
  Future<bool> startBackup(pg.FullBackupRequestData request) async {
    this.request = request;
    if (startError case final error?) throw error;
    return true;
  }

  @override
  Future<void> stop() async => calls.add('stop');

  @override
  Future<pg.FullBackupStateData?> state() async => now;

  @override
  Future<void> forgetEnd() async {
    calls.add('forgetEnd');
    if (now?.end != null) now = null;
  }
}

pg.FullBackupStateData _data({
  pg.FullBackupEndData? end,
  bool hasFolder = true,
  int? songCount,
  int? songsDone,
  int? percent,
  String? fileName,
  int? savedBytes,
  int? neededBytes,
  int? freeBytes,
  List<pg.FullBackupLeftOutData> leftOut = const [],
}) => pg.FullBackupStateData(
  end: end,
  folder: hasFolder ? pg.ExportFolder(treeUri: _treeUri, label: 'Backups') : null,
  songCount: songCount,
  songsDone: songsDone,
  percent: percent,
  fileName: fileName,
  savedBytes: savedBytes,
  leftOut: leftOut,
  neededBytes: neededBytes,
  freeBytes: freeBytes,
);

final _runningData = _data(songCount: 7, songsDone: 2, percent: 30);

FullBackupRequest _request(String smallZipPath, {String treeUri = _treeUri}) => FullBackupRequest(
  smallZipPath: smallZipPath,
  treeUri: treeUri,
  songs: const [FullBackupSong(mediaStoreId: 5, path: '/storage/one.mp3', title: 'One')],
  songBytes: 400,
  limits: const FullBackupLimits(
    maxFiles: 1,
    maxListBytes: 2,
    maxNamePartBytes: 3,
    maxNameParts: 4,
  ),
  maxMusicListBytes: 5,
);

Future<void> _sendFromKotlin(pg.FullBackupStateData state) =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.handlePlatformMessage(
      'dev.flutter.pigeon.music_player.FullBackupEvents.onFullBackupChanged',
      pg.FullBackupEvents.pigeonChannelCodec.encodeMessage([state]),
      (_) {},
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Kotlin', () {
    late _Host host;
    late PigeonFullBackupService service;

    setUp(() {
      host = _Host();
      service = PigeonFullBackupService(hostApi: host);
      addTearDown(service.dispose);
    });

    Future<FullBackupState?> stateOf(pg.FullBackupStateData data) {
      host.now = data;
      return service.states.first;
    }

    test('gets every part of the request', () async {
      expect(await service.start(_request('/cache/small.zip')), isTrue);
      final sent = host.request!;
      expect(
        (sent.smallZipPath, sent.treeUri, sent.songBytes),
        ('/cache/small.zip', _treeUri, 400),
      );
      final song = sent.songs.single;
      expect((song.mediaStoreId, song.path, song.title), (5, '/storage/one.mp3', 'One'));
      final limits = sent.limits;
      expect(
        (limits.maxEntries, limits.maxListBytes, limits.maxNamePartBytes, limits.maxNameParts),
        (1, 2, 3, 4),
      );
      expect(sent.maxMusicListBytes, 5);
    });

    test('a start that Kotlin refuses is a FullBackupException, any other error stays', () async {
      host.startError = PlatformException(code: 'full-backup', message: 'no picked folder');
      await expectLater(
        service.start(_request('/cache/small.zip')),
        throwsA(isA<FullBackupException>().having((e) => e.message, 'message', 'no picked folder')),
      );
      host.startError = PlatformException(code: 'channel-error');
      await expectLater(
        service.start(_request('/cache/small.zip')),
        throwsA(isA<PlatformException>()),
      );
    });

    test('each listener gets the state now, then the changes', () async {
      host.now = _runningData;
      final first = <FullBackupState?>[];
      service.states.listen(first.add);
      await pumpEventQueue();
      final second = <FullBackupState?>[];
      service.states.listen(second.add);
      await pumpEventQueue();
      await _sendFromKotlin(_data(end: pg.FullBackupEndData.stopped));
      expect(first, [isA<FullBackupRunning>(), isA<FullBackupStopped>()]);
      expect(second, [isA<FullBackupRunning>(), isA<FullBackupStopped>()]);
    });

    test('a forgotten end is gone for every listener, a running backup is not', () async {
      host.now = _data(end: pg.FullBackupEndData.failed);
      final states = <FullBackupState?>[];
      service.states.listen(states.add);
      await pumpEventQueue();
      await service.forgetEnd();
      await pumpEventQueue();
      expect(states, [isA<FullBackupFailed>(), isNull]);
      host.now = _runningData;
      await service.forgetEnd();
      await pumpEventQueue();
      expect(states.last, isA<FullBackupRunning>());
      await service.stop();
      expect(host.calls, ['forgetEnd', 'forgetEnd', 'stop']);
    });

    test('reads the running backup and every end', () async {
      final running = await stateOf(_runningData) as FullBackupRunning;
      expect((running.songCount, running.songsDone, running.percent), (7, 2, 30));
      expect(running.isPreparing, isFalse);
      final preparing = await stateOf(_data(songCount: 7, songsDone: 0)) as FullBackupRunning;
      expect((preparing.isPreparing, preparing.percent), (true, 0));
      expect(running.folder!.label, 'Backups');

      final leftOut = [
        pg.FullBackupLeftOutData(path: '/storage/two.mp3', title: 'Two', reason: 'unreadable'),
      ];
      final saved =
          await stateOf(
                _data(
                  end: pg.FullBackupEndData.saved,
                  songCount: 6,
                  fileName: 'full-backup-2026-12-29-0905.zip',
                  savedBytes: 900,
                  leftOut: leftOut,
                ),
              )
              as FullBackupSaved;
      expect(
        (saved.fileName, saved.songCount, saved.sizeBytes),
        ('full-backup-2026-12-29-0905.zip', 6, 900),
      );
      final song = saved.leftOut.single;
      expect((song.path, song.title, song.reason), ('/storage/two.mp3', 'Two', 'unreadable'));

      final noRoom =
          await stateOf(_data(end: pg.FullBackupEndData.noRoom, neededBytes: 50, freeBytes: 20))
              as FullBackupNoRoom;
      expect((noRoom.neededBytes, noRoom.freeBytes), (50, 20));
      final unknownRoom =
          await stateOf(_data(end: pg.FullBackupEndData.noRoom, neededBytes: 50))
              as FullBackupNoRoom;
      expect(unknownRoom.freeBytes, isNull);
      final cardLimit =
          await stateOf(_data(end: pg.FullBackupEndData.cardLimit, neededBytes: 60))
              as FullBackupCardLimit;
      expect(cardLimit.neededBytes, 60);
      final unreadable =
          await stateOf(_data(end: pg.FullBackupEndData.noSongReadable, leftOut: leftOut))
              as FullBackupNoSongReadable;
      expect(unreadable.leftOut.single.title, 'Two');
      final cutOff =
          await stateOf(_data(end: pg.FullBackupEndData.cutOff, hasFolder: false))
              as FullBackupCutOff;
      expect((cutOff.folder, cutOff.fileName), (null, null));
      expect(
        await stateOf(_data(end: pg.FullBackupEndData.folderGone)),
        isA<FullBackupFolderGone>(),
      );
      expect(await stateOf(_data(end: pg.FullBackupEndData.stopped)), isA<FullBackupStopped>());
      expect(await stateOf(_data(end: pg.FullBackupEndData.failed)), isA<FullBackupFailed>());
    });
  });

  group('the fake has the limits of the real one', () {
    late FakeFullBackupService service;
    late Directory folder;

    setUp(() {
      service = FakeFullBackupService();
      folder = Directory.systemTemp.createTempSync('full-backup-test-');
      addTearDown(() => folder.deleteSync(recursive: true));
    });

    String smallZip(String name) => (File('${folder.path}/$name')..writeAsBytesSync([1, 2])).path;

    test('one backup at a time, and only a taken file is gone', () async {
      final first = smallZip('first.zip');
      final second = smallZip('second.zip');
      expect(await service.start(_request(first)), isTrue);
      expect(await service.start(_request(second)), isFalse);
      expect(File(first).existsSync(), isFalse);
      expect(File(second).existsSync(), isTrue);
      expect(service.started.single.smallZip, [1, 2]);
    });

    test('an end stays until it is forgotten; a running backup can not be forgotten', () async {
      await service.start(_request(smallZip('small.zip')));
      await service.forgetEnd();
      expect(await service.states.first, isA<FullBackupRunning>());
      await service.stop();
      expect(await service.states.first, isA<FullBackupStopped>());
      await service.stop();
      expect(await service.states.first, isA<FullBackupStopped>());
      await service.forgetEnd();
      expect(await service.states.first, isNull);
    });

    test('refuses a folder that was not picked and a file that is not there', () async {
      final path = smallZip('small.zip');
      await expectLater(
        service.start(_request(path, treeUri: 'content://documents/document/1')),
        throwsA(isA<FullBackupException>()),
      );
      expect(File(path).existsSync(), isTrue);
      await expectLater(
        service.start(_request('${folder.path}/none.zip')),
        throwsA(isA<FullBackupException>()),
      );
    });
  });

  test('only Android makes full backups', () async {
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    FullBackupService serviceOn(TargetPlatform platform) {
      debugDefaultTargetPlatformOverride = platform;
      final container = ProviderContainer();
      addTearDown(container.dispose);
      return container.read(fullBackupServiceProvider);
    }

    expect(serviceOn(TargetPlatform.android).isAvailable, isTrue);
    final off = serviceOn(TargetPlatform.iOS);
    expect(off.isAvailable, isFalse);
    expect(await off.states.first, isNull);
    await expectLater(off.start(_request('/cache/small.zip')), throwsA(isA<FullBackupException>()));
  });
}
