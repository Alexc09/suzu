import 'dart:async';

import 'analysis_service.dart';
import 'models.dart';

/// In-memory [AnalysisService] for tests and screen work. The test sets what
/// each song analyses to; like the real one, a song it knows nothing about
/// fails to decode, and songs are analysed one at a time.
class FakeAnalysisService implements AnalysisService {
  FakeAnalysisService({this.hasPermission = true});

  bool hasPermission;

  /// What each MediaStore id analyses to.
  final Map<int, SongAnalysisResult> results = {};

  /// Songs that fail, and how.
  final Map<int, SongAnalysisFailure> failures = {};

  /// Every requested id, in call order.
  final List<int> requests = [];

  Future<void> _previous = Future.value();

  @override
  Future<SongAnalysisResult> analyseSong(int mediaStoreId) {
    requests.add(mediaStoreId);
    final run = _previous.then((_) => _analyse(mediaStoreId));
    _previous = run.then<void>((_) {}, onError: (_) {});
    return run;
  }

  SongAnalysisResult _analyse(int mediaStoreId) {
    if (!hasPermission) throw const AudioPermissionDeniedException();
    final failure = failures[mediaStoreId];
    if (failure != null) {
      throw SongAnalysisException(failure, 'Fake failure for $mediaStoreId');
    }
    final result = results[mediaStoreId];
    if (result == null) {
      throw SongAnalysisException(
        SongAnalysisFailure.decodeFailed,
        'No song with MediaStore id $mediaStoreId',
      );
    }
    return result;
  }
}
