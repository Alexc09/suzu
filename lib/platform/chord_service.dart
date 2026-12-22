import 'models/song_chords.dart';

export 'models/song_chords.dart';

/// News about one running analysis.
sealed class ChordAnalysisEvent {
  const ChordAnalysisEvent({required this.songId, required this.model});

  final int songId;
  final ChordModel model;
}

final class ChordAnalysisProgress extends ChordAnalysisEvent {
  const ChordAnalysisProgress({
    required super.songId,
    required super.model,
    required this.progress,
  });

  /// 0 to 1.
  final double progress;
}

final class ChordAnalysisFinished extends ChordAnalysisEvent {
  const ChordAnalysisFinished({required super.songId, required super.model, required this.result});

  final SongChords result;
}

final class ChordAnalysisFailed extends ChordAnalysisEvent {
  const ChordAnalysisFailed({required super.songId, required super.model, required this.reason});

  /// For the log, not for the screen.
  final String reason;
}

/// Works out the chords of a song on the phone.
abstract interface class ChordService {
  Stream<ChordAnalysisEvent> get events;

  /// Asks for the [events], once someone listens to them. Chords that finished while the app was
  /// closed come first.
  Future<void> startEvents();

  /// Starts the analysis. It goes on when the screen closes or another song starts. Asked again
  /// for the same song and model while it runs, it starts no second job. [title] names the song in
  /// the notification.
  Future<void> analyse({
    required int songId,
    required String uri,
    required String title,
    required ChordModel model,
  });

  /// Stops every analysis of [songId].
  Future<void> cancel({required int songId});
}
