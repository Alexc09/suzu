import 'dart:async';

import 'chord_service.dart';

/// [ChordService] for tests: the test says how each analysis goes on.
class FakeChordService implements ChordService {
  final _events = StreamController<ChordAnalysisEvent>.broadcast(sync: true);

  /// Every job that was really started, in order.
  final List<({int songId, String uri, ChordModel model})> started = [];
  final List<int> cancelled = [];
  final Set<(int, ChordModel)> _running = {};

  bool isRunning(int songId, ChordModel model) => _running.contains((songId, model));

  @override
  Stream<ChordAnalysisEvent> get events => _events.stream;

  /// Chords that finished while the app was closed: sent once the app asks for the events.
  final List<({int songId, SongChords result})> finishedWhileClosed = [];

  @override
  Future<void> startEvents() async {
    // The answer of the phone never comes at once.
    await Future<void>.value();
    for (final (:songId, :result) in finishedWhileClosed) {
      finish(songId, result);
    }
    finishedWhileClosed.clear();
  }

  @override
  Future<void> analyse({
    required int songId,
    required String uri,
    required String title,
    required ChordModel model,
  }) async {
    if (_running.add((songId, model))) started.add((songId: songId, uri: uri, model: model));
  }

  @override
  Future<void> cancel({required int songId}) async {
    cancelled.add(songId);
    _running.removeWhere((job) => job.$1 == songId);
  }

  void sendProgress(int songId, double progress, {ChordModel model = ChordModel.fast}) =>
      _events.add(ChordAnalysisProgress(songId: songId, model: model, progress: progress));

  void finish(int songId, SongChords result) {
    _running.remove((songId, result.model));
    _events.add(ChordAnalysisFinished(songId: songId, model: result.model, result: result));
  }

  void fail(int songId, {ChordModel model = ChordModel.fast, String reason = 'made-up failure'}) {
    _running.remove((songId, model));
    _events.add(ChordAnalysisFailed(songId: songId, model: model, reason: reason));
  }

  Future<void> dispose() => _events.close();
}
