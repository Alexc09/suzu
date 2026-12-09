import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/platform/bridge/bridge.g.dart' as pg;
import 'package:music_player/platform/chord_service.dart';
import 'package:music_player/platform/pigeon_chord_service.dart';

void main() {
  final messenger = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;

  Future<void> send(String method, List<Object?> arguments) => messenger.handlePlatformMessage(
    'dev.flutter.pigeon.music_player.ChordEvents.$method',
    pg.ChordEvents.pigeonChannelCodec.encodeMessage(arguments),
    (_) {},
  );

  test('the events of the bridge arrive as the events of the service', () async {
    final service = PigeonChordService();
    addTearDown(service.dispose);
    final events = <ChordAnalysisEvent>[];
    service.events.listen(events.add);

    await send('onProgress', [7, pg.ChordModelChoice.fast, 0.5]);
    await send('onFinished', [
      7,
      pg.ChordModelChoice.fast,
      pg.SongChordsData(
        chords: [
          pg.ChordData(startMs: 0, endMs: 1500, quality: ''),
          pg.ChordData(
            startMs: 1500,
            endMs: 3000,
            rootPitchClass: 9,
            quality: 'm7',
            bassPitchClass: 7,
          ),
        ],
        beatsMs: [500, 1000],
        keyPitchClass: 3,
        isMinorKey: true,
      ),
    ]);
    await send('onFailed', [8, pg.ChordModelChoice.detailed, pg.ChordFailureReason.modelMissing]);
    await pumpEventQueue();

    expect((events[0] as ChordAnalysisProgress).progress, 0.5);
    expect(
      (events[1] as ChordAnalysisFinished).result,
      const SongChords(
        model: ChordModel.fast,
        chords: [
          SongChord(start: Duration.zero, end: Duration(milliseconds: 1500), rootPitchClass: null),
          SongChord(
            start: Duration(milliseconds: 1500),
            end: Duration(seconds: 3),
            rootPitchClass: 9,
            quality: 'm7',
            bassPitchClass: 7,
          ),
        ],
        beats: [Duration(milliseconds: 500), Duration(seconds: 1)],
        keyPitchClass: 3,
        isMinorKey: true,
      ),
    );
    final failed = events[2] as ChordAnalysisFailed;
    expect((failed.songId, failed.model, failed.reason), (8, ChordModel.detailed, 'modelMissing'));
  });
}
