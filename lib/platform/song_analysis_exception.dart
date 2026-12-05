/// Why a song could not be analysed.
enum SongAnalysisFailure {
  /// The model files are not in the app (a build without them).
  modelsMissing('analysis-models-missing'),

  /// The file could not be read or decoded.
  decodeFailed('analysis-decode-failed'),

  /// The song is shorter than one analysis window (about 2 s).
  tooShort('analysis-too-short');

  const SongAnalysisFailure(this.platformCode);

  /// The error code the Kotlin side sends (AnalysisBridge).
  final String platformCode;

  static SongAnalysisFailure? fromPlatformCode(String code) {
    for (final failure in values) {
      if (failure.platformCode == code) return failure;
    }
    return null;
  }
}

/// Thrown by `AnalysisService.analyseSong` when a song can't be analysed.
class SongAnalysisException implements Exception {
  const SongAnalysisException(this.failure, this.message);

  final SongAnalysisFailure failure;
  final String message;

  @override
  String toString() => 'SongAnalysisException(${failure.name}): $message';
}
