import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/platform/bridge/bridge.g.dart' as pg;
import 'package:music_player/platform/pigeon_song_file_service.dart';
import 'package:music_player/platform/song_file_service.dart';

void main() {
  final messenger = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const channels = 'dev.flutter.pigeon.music_player';
  final codec = pg.SongFileHostApi.pigeonChannelCodec;
  late PigeonSongFileService service;

  setUp(() {
    service = PigeonSongFileService();
    addTearDown(service.dispose);
  });

  /// Lets the phone answer [method]; returns what it was asked.
  List<Object?> answer(String method, List<Object?> Function() reply) {
    final channel = '$channels.SongFileHostApi.$method';
    final asked = <Object?>[];
    messenger.setMockMessageHandler(channel, (message) async {
      if (message != null) asked.addAll(codec.decodeMessage(message)! as List<Object?>);
      return codec.encodeMessage(reply());
    });
    addTearDown(() => messenger.setMockMessageHandler(channel, null));
    return asked;
  }

  pg.SongFileStatusData running(int? percent) => pg.SongFileStatusData(
    songId: 7,
    fileName: 'Mine.mp3',
    percent: percent,
    isRunning: true,
    hasEqualizer: false,
  );

  Future<void> send(pg.SongFileStatusData status) => messenger.handlePlatformMessage(
    '$channels.SongFileEvents.onSongFileStatus',
    codec.encodeMessage([status]),
    (_) {},
  );

  test('steps and the end arrive, also without a percent', () async {
    final heard = <SongFileStatus>[];
    service.statuses.listen(heard.add);
    await send(running(null));
    await send(
      pg.SongFileStatusData(
        songId: 7,
        fileName: 'Mine.mp3',
        percent: 100,
        isRunning: false,
        savedMediaStoreId: 70,
        savedBytes: 5000,
        folder: pg.ExportFolder(
          treeUri: 'tree:live',
          storageRoot: 'primary',
          relativePath: 'Music/Live',
          label: 'Live',
        ),
        hasEqualizer: true,
      ),
    );
    final [step, end] = heard;
    expect((step.isRunning, step.percent, step.folder), (true, null, null));
    expect(end.isSaved, isTrue);
    expect((end.songId, end.fileName, end.percent), (7, 'Mine.mp3', 100));
    expect((end.savedMediaStoreId, end.savedBytes, end.hasEqualizer), (70, 5000, true));
    expect((end.folder!.treeUri, end.folder!.relativePath), ('tree:live', 'Music/Live'));
  });

  test('a plan keeps its numbers and every problem its meaning', () async {
    for (final problem in pg.SongFileProblemData.values) {
      final asked = answer(
        'plan',
        () => [
          pg.SongFilePlanData(
            extension: 'wma',
            kbps: 320,
            expectedBytes: 5,
            neededBytes: 10,
            freeBytes: 20,
            problem: problem,
          ),
        ],
      );
      final plan = await service.plan(101, treeUri: 'tree:live');
      expect(asked, [101, 'tree:live']);
      expect((plan.extension, plan.kbps), ('wma', 320));
      expect((plan.expectedBytes, plan.neededBytes, plan.freeBytes), (5, 10, 20));
      expect(plan.problem!.name, problem.name);
    }
  });

  test('a request arrives whole', () async {
    final asked = answer('start', () => [false]);
    final isStarted = await service.start(
      const SongFileRequest(
        mediaStoreId: 101,
        songId: 7,
        title: 'Mine',
        nameWithoutExtension: 'Mine (Edited)',
        treeUri: 'tree:live',
        withEqualizer: true,
      ),
    );
    expect(isStarted, isFalse);
    final request = asked.single! as pg.SongFileRequestData;
    expect((request.mediaStoreId, request.songId, request.title), (101, 7, 'Mine'));
    expect(request.nameWithoutExtension, 'Mine (Edited)');
    expect((request.treeUri, request.withEqualizer), ('tree:live', true));
  });

  test('a call that fails says its problem; another error stays what it is', () async {
    answer('namesIn', () => ['song-file', 'gone', pg.SongFileProblemData.folderUnavailable]);
    await expectLater(
      service.namesIn(treeUri: 'tree:live'),
      throwsA(
        isA<SongFileException>().having(
          (error) => error.problem,
          'problem',
          SongFileProblem.folderUnavailable,
        ),
      ),
    );
    answer('namesIn', () => ['IllegalStateException', 'made up', null]);
    await expectLater(service.namesIn(), throwsA(isA<PlatformException>()));
  });

  test('the last status is heard before cancel completes', () async {
    final heard = <String>[];
    service.statuses.listen((status) => heard.add('status'));
    const channel = '$channels.SongFileHostApi.cancel';
    messenger.setMockMessageHandler(channel, (_) async {
      await send(running(3)..isRunning = false);
      return codec.encodeMessage([null]);
    });
    addTearDown(() => messenger.setMockMessageHandler(channel, null));
    await service.cancel();
    heard.add('cancelled');
    expect(heard, ['status', 'cancelled']);
  });

  test('the running save, or none', () async {
    answer('getStatus', () => [null]);
    expect(await service.status(), isNull);
    answer('getStatus', () => [running(40)]);
    expect((await service.status())!.percent, 40);
  });
}
