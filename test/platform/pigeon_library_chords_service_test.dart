import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/platform/bridge/bridge.g.dart' as pg;
import 'package:music_player/platform/library_chords_service.dart';
import 'package:music_player/platform/models/song_chords.dart';
import 'package:music_player/platform/pigeon_library_chords_service.dart';

void main() {
  final messenger = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const channels = 'dev.flutter.pigeon.music_player';

  test('the status of the bridge arrives as the status of the service', () async {
    final service = PigeonLibraryChordsService();
    addTearDown(service.dispose);
    final statuses = <LibraryChordsStatus>[];
    service.statuses.listen(statuses.add);
    await messenger.handlePlatformMessage(
      '$channels.LibraryChordsEvents.onStatusChanged',
      pg.LibraryChordsEvents.pigeonChannelCodec.encodeMessage([
        pg.LibraryChordsStatusData(
          activity: pg.LibraryChordsActivity.waitingForSongAnalysis,
          model: pg.ChordModelChoice.detailed,
          doneCount: 120,
          totalCount: 640,
          failedIds: [5],
          givenUpIds: [6],
          waitingResultCount: 2,
          detailedWorkPerMusic: 0.8,
        ),
      ]),
      (_) {},
    );
    await pumpEventQueue();
    final status = statuses.single;
    expect(status.activity, LibraryChordsActivity.waitingForSongAnalysis);
    expect((status.model, status.doneCount, status.totalCount), (ChordModel.detailed, 120, 640));
    expect(status.failedIds, {5});
    expect(status.givenUpIds, {6});
    expect(status.waitingResultCount, 2);
    expect(status.workPerMusic, {ChordModel.detailed: 0.8});
    expect(status.hasSongsLeft, isTrue);
  });

  test('results keep their song, its length and the model', () async {
    const channel = '$channels.LibraryChordsHostApi.takeResults';
    messenger.setMockMessageHandler(
      channel,
      (_) async => pg.LibraryChordsHostApi.pigeonChannelCodec.encodeMessage([
        [
          pg.LibraryChordsResultData(
            mediaStoreId: 7,
            durationMs: 200000,
            model: pg.ChordModelChoice.detailed,
            chords: pg.SongChordsData(
              chords: [pg.ChordData(startMs: 0, endMs: 1500, rootPitchClass: 9, quality: 'm')],
              beatsMs: [500],
              keyPitchClass: 9,
              isMinorKey: true,
            ),
          ),
        ],
      ]),
    );
    addTearDown(() => messenger.setMockMessageHandler(channel, null));
    final service = PigeonLibraryChordsService();
    addTearDown(service.dispose);
    final result = (await service.takeResults(5)).single;
    expect((result.mediaStoreId, result.durationMs), (7, 200000));
    expect(result.chords.model, ChordModel.detailed);
    expect(result.chords.chords.single.rootPitchClass, 9);
  });
}
