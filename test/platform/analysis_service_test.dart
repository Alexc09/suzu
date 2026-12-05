import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/platform/bridge/bridge.g.dart' as pg;
import 'package:music_player/platform/fake_analysis_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/pigeon_analysis_service.dart';

/// Host API that answers like Kotlin's AnalysisBridge.
class _RecordingAnalysisHostApi extends pg.AnalysisHostApi {
  final List<int> calls = [];
  PlatformException? nextError;

  @override
  Future<pg.SongAnalysisResult> analyseSong(int mediaStoreId) async {
    calls.add(mediaStoreId);
    final error = nextError;
    if (error != null) throw error;
    return pg.SongAnalysisResult(
      embeddingFloat32Le: Uint8List.fromList([0, 0, 128, 63]),
      styles: [
        pg.AnalysedStyle(label: 'Pop---K-pop', score: 0.6),
        pg.AnalysedStyle(label: 'Electronic---Synth-pop', score: 0.2),
      ],
      hasVocals: true,
      voiceProbability: 0.9,
      danceability: 0.5,
      moodHappy: 0.4,
      moodSad: 0.3,
      moodRelaxed: 0.2,
      moodAggressive: 0.1,
      party: 0.7,
      acoustic: 0.05,
      electronic: 0.8,
      instrumentScores: {'piano': 0.1, 'drums': 0.6},
      timings: pg.AnalysisTimings(
        sampleRate: 44100,
        audioDurationMs: 240000,
        patchCount: 241,
        modelLoadMs: 900,
        decodeMs: 1200,
        resampleMelMs: 300,
        effnetMs: 2000,
        headsMs: 10,
      ),
    );
  }
}

SongAnalysisResult _result(String topStyle) => SongAnalysisResult(
  embeddingBytes: Uint8List(1280 * 4),
  styles: [AnalysedStyle(topStyle, 0.5)],
  hasVocals: false,
  voiceProbability: 0.1,
  danceability: 0.2,
  moodHappy: 0.3,
  moodSad: 0.4,
  moodRelaxed: 0.5,
  moodAggressive: 0.6,
  party: 0.1,
  acoustic: 0.9,
  electronic: 0.1,
  instrumentScores: const {'piano': 0.97},
  timings: const AnalysisTimings(
    sampleRate: 44100,
    audioDuration: Duration(minutes: 4),
    patchCount: 241,
    modelLoad: Duration.zero,
    decode: Duration(seconds: 1),
    resampleAndMel: Duration(milliseconds: 300),
    effnet: Duration(seconds: 2),
    heads: Duration(milliseconds: 10),
  ),
);

void main() {
  group('PigeonAnalysisService', () {
    late _RecordingAnalysisHostApi hostApi;
    late PigeonAnalysisService service;

    setUp(() {
      hostApi = _RecordingAnalysisHostApi();
      service = PigeonAnalysisService(hostApi: hostApi);
    });

    test('passes the MediaStore id and converts every field', () async {
      final result = await service.analyseSong(42);

      expect(hostApi.calls, [42]);
      expect(result.embeddingBytes, [0, 0, 128, 63]);
      expect(result.styles, const [
        AnalysedStyle('Pop---K-pop', 0.6),
        AnalysedStyle('Electronic---Synth-pop', 0.2),
      ]);
      expect(result.hasVocals, isTrue);
      expect(result.voiceProbability, 0.9);
      expect(
        [result.danceability, result.moodHappy, result.moodSad],
        [0.5, 0.4, 0.3],
      );
      expect([result.moodRelaxed, result.moodAggressive], [0.2, 0.1]);
      expect([result.party, result.acoustic, result.electronic], [
        0.7,
        0.05,
        0.8,
      ]);
      expect(result.instrumentScores, {'piano': 0.1, 'drums': 0.6});
      expect(result.timings.sampleRate, 44100);
      expect(result.timings.audioDuration, const Duration(minutes: 4));
      expect(result.timings.patchCount, 241);
      expect(result.timings.total, const Duration(milliseconds: 4410));
    });

    for (final failure in SongAnalysisFailure.values) {
      test('turns Kotlin code ${failure.platformCode} into $failure', () {
        hostApi.nextError = PlatformException(
          code: failure.platformCode,
          message: 'why',
        );
        expect(
          service.analyseSong(1),
          throwsA(
            isA<SongAnalysisException>()
                .having((e) => e.failure, 'failure', failure)
                .having((e) => e.message, 'message', 'why'),
          ),
        );
      });
    }

    test('turns a missing permission into AudioPermissionDeniedException', () {
      hostApi.nextError = PlatformException(
        code: AudioPermissionDeniedException.platformCode,
      );
      expect(
        service.analyseSong(1),
        throwsA(isA<AudioPermissionDeniedException>()),
      );
    });

    test('passes other platform errors on unchanged', () {
      hostApi.nextError = PlatformException(code: 'something-else');
      expect(service.analyseSong(1), throwsA(isA<PlatformException>()));
    });
  });

  group('FakeAnalysisService', () {
    test('returns the result set for a song and records the request', () async {
      final fake = FakeAnalysisService()..results[7] = _result('Jazz---Fusion');

      final result = await fake.analyseSong(7);

      expect(result.styles.single.label, 'Jazz---Fusion');
      expect(fake.requests, [7]);
    });

    test('an unknown song fails to decode, like a missing file', () {
      expect(
        FakeAnalysisService().analyseSong(99),
        throwsA(
          isA<SongAnalysisException>().having(
            (e) => e.failure,
            'failure',
            SongAnalysisFailure.decodeFailed,
          ),
        ),
      );
    });

    test('a set failure is thrown, and later songs still run', () async {
      final fake = FakeAnalysisService()
        ..failures[1] = SongAnalysisFailure.tooShort
        ..results[2] = _result('Pop---J-pop');

      final first = fake.analyseSong(1);
      final second = fake.analyseSong(2);

      await expectLater(first, throwsA(isA<SongAnalysisException>()));
      expect((await second).styles.single.label, 'Pop---J-pop');
    });

    test('without the permission it throws like the real one', () {
      final fake = FakeAnalysisService(hasPermission: false)
        ..results[1] = _result('Pop---J-pop');
      expect(
        fake.analyseSong(1),
        throwsA(isA<AudioPermissionDeniedException>()),
      );
    });
  });
}
