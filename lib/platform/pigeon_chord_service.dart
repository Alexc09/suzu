import 'dart:async';

import 'bridge/bridge.g.dart' as pg;
import 'chord_service.dart';

/// [ChordService] backed by the Kotlin ChordBridge.
class PigeonChordService implements ChordService {
  PigeonChordService({pg.ChordHostApi? hostApi}) : _hostApi = hostApi ?? pg.ChordHostApi() {
    pg.ChordEvents.setUp(_ChordEventsReceiver(_events.add));
  }

  final pg.ChordHostApi _hostApi;
  final _events = StreamController<ChordAnalysisEvent>.broadcast();

  @override
  Stream<ChordAnalysisEvent> get events => _events.stream;

  @override
  Future<void> startEvents() => _hostApi.startEvents();

  @override
  Future<void> analyse({
    required int songId,
    required String uri,
    required String title,
    required ChordModel model,
  }) => _hostApi.analyse(songId, uri, title, chordModelChoiceOf(model));

  @override
  Future<void> cancel({required int songId}) => _hostApi.cancel(songId);

  void dispose() {
    pg.ChordEvents.setUp(null);
    _events.close();
  }
}

class _ChordEventsReceiver implements pg.ChordEvents {
  _ChordEventsReceiver(this._add);

  final void Function(ChordAnalysisEvent) _add;

  @override
  void onProgress(int songId, pg.ChordModelChoice model, double done) =>
      _add(ChordAnalysisProgress(songId: songId, model: chordModelOf(model), progress: done));

  @override
  void onFinished(int songId, pg.ChordModelChoice model, pg.SongChordsData chords) => _add(
    ChordAnalysisFinished(
      songId: songId,
      model: chordModelOf(model),
      result: songChordsOf(chords, model),
    ),
  );

  @override
  void onFailed(int songId, pg.ChordModelChoice model, pg.ChordFailureReason reason) =>
      _add(ChordAnalysisFailed(songId: songId, model: chordModelOf(model), reason: reason.name));
}

ChordModel chordModelOf(pg.ChordModelChoice model) => switch (model) {
  pg.ChordModelChoice.fast => ChordModel.fast,
  pg.ChordModelChoice.detailed => ChordModel.detailed,
};

pg.ChordModelChoice chordModelChoiceOf(ChordModel model) => switch (model) {
  ChordModel.fast => pg.ChordModelChoice.fast,
  ChordModel.detailed => pg.ChordModelChoice.detailed,
};

SongChords songChordsOf(pg.SongChordsData chords, pg.ChordModelChoice model) => SongChords(
  model: chordModelOf(model),
  chords: [
    for (final chord in chords.chords)
      SongChord(
        start: Duration(milliseconds: chord.startMs),
        end: Duration(milliseconds: chord.endMs),
        rootPitchClass: chord.rootPitchClass,
        quality: chord.quality,
        bassPitchClass: chord.bassPitchClass,
      ),
  ],
  beats: [for (final beat in chords.beatsMs) Duration(milliseconds: beat)],
  keyPitchClass: chords.keyPitchClass,
  isMinorKey: chords.isMinorKey,
);
