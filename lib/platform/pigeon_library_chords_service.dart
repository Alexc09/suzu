import 'dart:async';

import 'bridge/bridge.g.dart' as pg;
import 'library_chords_service.dart';
import 'models/song_chords.dart';
import 'pigeon_chord_service.dart';

/// [LibraryChordsService] backed by the Kotlin LibraryChordsBridge.
class PigeonLibraryChordsService implements LibraryChordsService {
  PigeonLibraryChordsService({pg.LibraryChordsHostApi? hostApi})
    : _hostApi = hostApi ?? pg.LibraryChordsHostApi() {
    pg.LibraryChordsEvents.setUp(_StatusReceiver(_statuses.add));
  }

  final pg.LibraryChordsHostApi _hostApi;
  final _statuses = StreamController<LibraryChordsStatus>.broadcast();

  @override
  Stream<LibraryChordsStatus> get statuses => _statuses.stream;

  @override
  Future<LibraryChordsStatus> status() async => _statusOf(await _hostApi.getStatus());

  @override
  Future<void> start(
    List<LibraryChordsSong> songs, {
    required ChordModel model,
    required bool onlyWhileCharging,
  }) => _hostApi.start(_dataOf(songs), chordModelChoiceOf(model), onlyWhileCharging);

  @override
  Future<void> follow(List<LibraryChordsSong> songs) => _hostApi.follow(_dataOf(songs));

  @override
  Future<void> setOnlyWhileCharging(bool onlyWhileCharging) =>
      _hostApi.setOnlyWhileCharging(onlyWhileCharging);

  @override
  Future<void> setAllowed(bool isAllowed) => _hostApi.setAllowed(isAllowed);

  @override
  Future<void> stop() => _hostApi.stop();

  @override
  Future<void> songFilesChanged(List<int> mediaStoreIds, {required bool isSoundSame}) =>
      _hostApi.songFilesChanged(mediaStoreIds, isSoundSame);

  @override
  Future<List<LibraryChordsResult>> takeResults(int maxCount) async => [
    for (final result in await _hostApi.takeResults(maxCount))
      (
        mediaStoreId: result.mediaStoreId,
        durationMs: result.durationMs,
        chords: songChordsOf(result.chords, result.model),
      ),
  ];

  @override
  Future<void> confirmResults(List<int> mediaStoreIds) => _hostApi.confirmResults(mediaStoreIds);

  void dispose() {
    pg.LibraryChordsEvents.setUp(null);
    _statuses.close();
  }

  static List<pg.LibraryChordsSongData> _dataOf(List<LibraryChordsSong> songs) => [
    for (final song in songs)
      pg.LibraryChordsSongData(mediaStoreId: song.mediaStoreId, durationMs: song.durationMs),
  ];
}

class _StatusReceiver implements pg.LibraryChordsEvents {
  _StatusReceiver(this._add);

  final void Function(LibraryChordsStatus) _add;

  @override
  void onStatusChanged(pg.LibraryChordsStatusData status) => _add(_statusOf(status));
}

LibraryChordsStatus _statusOf(pg.LibraryChordsStatusData status) => LibraryChordsStatus(
  activity: switch (status.activity) {
    pg.LibraryChordsActivity.idle => LibraryChordsActivity.idle,
    pg.LibraryChordsActivity.running => LibraryChordsActivity.running,
    pg.LibraryChordsActivity.waitingForCharging => LibraryChordsActivity.waitingForCharging,
    pg.LibraryChordsActivity.waitingForSongAnalysis => LibraryChordsActivity.waitingForSongAnalysis,
  },
  model: chordModelOf(status.model),
  doneCount: status.doneCount,
  totalCount: status.totalCount,
  failedIds: status.failedIds.toSet(),
  givenUpIds: status.givenUpIds.toSet(),
  waitingResultCount: status.waitingResultCount,
  workPerMusic: {
    ChordModel.fast: ?status.fastWorkPerMusic,
    ChordModel.detailed: ?status.detailedWorkPerMusic,
  },
);
