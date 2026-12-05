import 'package:flutter/services.dart';

import 'analysis_service.dart';
import 'bridge/bridge.g.dart' as pg;
import 'models.dart';

/// [AnalysisService] backed by the Kotlin AnalysisBridge.
class PigeonAnalysisService implements AnalysisService {
  PigeonAnalysisService({pg.AnalysisHostApi? hostApi})
    : _hostApi = hostApi ?? pg.AnalysisHostApi();

  final pg.AnalysisHostApi _hostApi;

  @override
  Future<SongAnalysisResult> analyseSong(int mediaStoreId) async {
    try {
      return songAnalysisFromBridge(await _hostApi.analyseSong(mediaStoreId));
    } on PlatformException catch (error) {
      if (error.code == AudioPermissionDeniedException.platformCode) {
        throw const AudioPermissionDeniedException();
      }
      final failure = SongAnalysisFailure.fromPlatformCode(error.code);
      if (failure == null) rethrow;
      throw SongAnalysisException(failure, error.message ?? failure.name);
    }
  }
}

/// The bridge's analysis result as the app's model.
SongAnalysisResult songAnalysisFromBridge(pg.SongAnalysisResult result) {
  final t = result.timings;
  Duration ms(int value) => Duration(milliseconds: value);
  return SongAnalysisResult(
    embeddingBytes: result.embeddingFloat32Le,
    styles: List.unmodifiable([
      for (final style in result.styles)
        AnalysedStyle(style.label, style.score),
    ]),
    hasVocals: result.hasVocals,
    voiceProbability: result.voiceProbability,
    danceability: result.danceability,
    moodHappy: result.moodHappy,
    moodSad: result.moodSad,
    moodRelaxed: result.moodRelaxed,
    moodAggressive: result.moodAggressive,
    party: result.party,
    acoustic: result.acoustic,
    electronic: result.electronic,
    instrumentScores: Map.unmodifiable(result.instrumentScores),
    timings: AnalysisTimings(
      sampleRate: t.sampleRate,
      audioDuration: ms(t.audioDurationMs),
      patchCount: t.patchCount,
      modelLoad: ms(t.modelLoadMs),
      decode: ms(t.decodeMs),
      resampleAndMel: ms(t.resampleMelMs),
      effnet: ms(t.effnetMs),
      heads: ms(t.headsMs),
    ),
  );
}
