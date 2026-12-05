import 'models.dart';

/// Makes a song's AI tags on the phone (style, vocals, moods, Sound,
/// instruments and the embedding for similar songs).
abstract interface class AnalysisService {
  /// Analyses the song with this MediaStore id. Takes a few seconds; songs
  /// are analysed one at a time, so calls made together queue up. Throws
  /// [AudioPermissionDeniedException] without the audio permission and
  /// [SongAnalysisException] when the song can't be analysed.
  Future<SongAnalysisResult> analyseSong(int mediaStoreId);
}
