import 'dart:async';

import 'library_chords_service.dart';
import 'models/song_chords.dart';

/// [LibraryChordsService] for tests, with the rules of the real run; the test says when a song is done.
class FakeLibraryChordsService implements LibraryChordsService {
  final _statuses = StreamController<LibraryChordsStatus>.broadcast(sync: true);
  final Map<int, LibraryChordsResult> _results = {};
  final Set<int> _failed = {};
  final Set<int> givenUp = {};
  final Map<ChordModel, double> workPerMusic = {};
  int _done = 0;

  List<LibraryChordsSong> pending = [];
  ChordModel model = ChordModel.fast;
  bool onlyWhileCharging = true;
  bool isAllowed = true;

  /// While songs are left; [LibraryChordsActivity.idle] otherwise.
  LibraryChordsActivity activity = LibraryChordsActivity.running;

  LibraryChordsStatus get _status => LibraryChordsStatus(
    activity: pending.isEmpty || !isAllowed ? LibraryChordsActivity.idle : activity,
    model: model,
    doneCount: _done,
    totalCount: _done + pending.length,
    failedIds: {..._failed},
    givenUpIds: {...givenUp},
    waitingResultCount: _results.length,
    workPerMusic: {...workPerMusic},
  );

  void send() => _statuses.add(_status);

  /// The next song is done; [chords] null: it failed. The app hears it with [send].
  void finishNext(SongChords? chords) {
    final song = pending.first;
    pending = pending.sublist(1);
    _done++;
    if (chords == null) {
      _failed.add(song.mediaStoreId);
    } else {
      _results[song.mediaStoreId] = (
        mediaStoreId: song.mediaStoreId,
        durationMs: song.durationMs,
        chords: chords,
      );
    }
  }

  @override
  Stream<LibraryChordsStatus> get statuses => _statuses.stream;

  @override
  Future<LibraryChordsStatus> status() async => _status;

  @override
  Future<void> start(
    List<LibraryChordsSong> songs, {
    required ChordModel model,
    required bool onlyWhileCharging,
  }) async {
    this.model = model;
    this.onlyWhileCharging = onlyWhileCharging;
    _done = 0;
    _failed.clear();
    pending = [
      for (final song in songs)
        if (!givenUp.contains(song.mediaStoreId)) song,
    ];
    send();
  }

  @override
  Future<void> follow(List<LibraryChordsSong> songs) async {
    if (pending.isEmpty) return;
    pending = [
      for (final song in songs)
        if (!_failed.contains(song.mediaStoreId) &&
            !givenUp.contains(song.mediaStoreId) &&
            !_results.containsKey(song.mediaStoreId))
          song,
    ];
    send();
  }

  @override
  Future<void> setOnlyWhileCharging(bool onlyWhileCharging) async =>
      this.onlyWhileCharging = onlyWhileCharging;

  @override
  Future<void> setAllowed(bool isAllowed) async {
    this.isAllowed = isAllowed;
    send();
  }

  @override
  Future<void> stop() async {
    pending = [];
    _done = 0;
    _failed.clear();
    send();
  }

  @override
  Future<void> songFilesChanged(List<int> mediaStoreIds, {required bool isSoundSame}) async {
    if (!isSoundSame) mediaStoreIds.forEach(_results.remove);
  }

  @override
  Future<List<LibraryChordsResult>> takeResults(int maxCount) async =>
      _results.values.take(maxCount).toList();

  @override
  Future<void> confirmResults(List<int> mediaStoreIds) async {
    mediaStoreIds.forEach(_results.remove);
    send();
  }

  Future<void> dispose() => _statuses.close();
}
