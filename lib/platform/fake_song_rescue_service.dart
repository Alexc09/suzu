import 'dart:async';

import 'song_rescue_service.dart';

/// [SongRescueService] for tests: broken songs are made-up entries.
class FakeSongRescueService implements SongRescueService {
  final List<BrokenSong> broken = [];

  /// The next answers of [putBack]; with none left, songs are put back.
  final List<SongPutBackResult> nextResults = [];

  /// When set, [putBack] waits for it.
  Completer<void>? gate;
  final List<int> putBackIds = [];

  @override
  Future<List<BrokenSong>> findBroken() async => [...broken];

  @override
  Future<SongPutBackResult> putBack(
    int mediaStoreId, {
    required Future<void> Function() beforeWrite,
  }) async {
    putBackIds.add(mediaStoreId);
    await gate?.future;
    final result = nextResults.isEmpty
        ? (outcome: SongPutBackOutcome.putBack, rescuedPath: null, otherFilePath: null)
        : nextResults.removeAt(0);
    if (result.outcome != SongPutBackOutcome.accessDenied) await beforeWrite();
    final isSettled = result.outcome == SongPutBackOutcome.putBack || result.rescuedPath != null;
    if (isSettled) broken.removeWhere((song) => song.mediaStoreId == mediaStoreId);
    return result;
  }
}
