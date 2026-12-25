import 'package:flutter/foundation.dart';

import 'models/song_chords.dart';

/// One song for the run: its MediaStore id and its length in the library.
typedef LibraryChordsSong = ({int mediaStoreId, int durationMs});

/// What "Analyse chords for all songs" is doing.
enum LibraryChordsActivity {
  /// No song is left, or the AI features are off.
  idle,
  running,

  /// The user wants analysis only while charging.
  waitingForCharging,
  waitingForSongAnalysis,
}

@immutable
class LibraryChordsStatus {
  const LibraryChordsStatus({
    required this.activity,
    this.model = ChordModel.fast,
    this.doneCount = 0,
    this.totalCount = 0,
    this.failedIds = const {},
    this.givenUpIds = const {},
    this.waitingResultCount = 0,
    this.workPerMusic = const {},
  });

  static const none = LibraryChordsStatus(activity: LibraryChordsActivity.idle);

  final LibraryChordsActivity activity;

  /// Of the run now, or of the last one.
  final ChordModel model;

  /// Songs of the run that are done, the failed ones too. Both counts are 0 after Stop; they stay
  /// when the run has ended by itself.
  final int doneCount;
  final int totalCount;

  /// MediaStore ids: songs of this run without a result, and songs that are not tried again in this
  /// version of the app, because it ended on them.
  final Set<int> failedIds;
  final Set<int> givenUpIds;

  /// Results the app has not taken yet.
  final int waitingResultCount;

  /// This phone's time of work for each second of music, for the models it has measured.
  final Map<ChordModel, double> workPerMusic;

  /// Songs of the run that got chords.
  int get analysedCount => doneCount - failedIds.length;

  bool get hasSongsLeft => doneCount < totalCount;
  bool get isFinished => totalCount > 0 && !hasSongsLeft;

  @override
  bool operator ==(Object other) =>
      other is LibraryChordsStatus &&
      other.activity == activity &&
      other.model == model &&
      other.doneCount == doneCount &&
      other.totalCount == totalCount &&
      setEquals(other.failedIds, failedIds) &&
      setEquals(other.givenUpIds, givenUpIds) &&
      other.waitingResultCount == waitingResultCount &&
      mapEquals(other.workPerMusic, workPerMusic);

  @override
  int get hashCode => Object.hash(
    activity,
    model,
    doneCount,
    totalCount,
    Object.hashAllUnordered(failedIds),
    Object.hashAllUnordered(givenUpIds),
    waitingResultCount,
  );
}

/// The chords of one song of the run. [durationMs]: the song's length when its analysis started.
typedef LibraryChordsResult = ({int mediaStoreId, int durationMs, SongChords chords});

/// The run over all songs (Kotlin, WorkManager). It goes on without the app and after a restart; its
/// results wait there until the app takes them and says they are saved.
abstract interface class LibraryChordsService {
  Stream<LibraryChordsStatus> get statuses;

  Future<LibraryChordsStatus> status();

  /// A new run, in place of the one before.
  Future<void> start(
    List<LibraryChordsSong> songs, {
    required ChordModel model,
    required bool onlyWhileCharging,
  });

  /// All songs without chords now. Does nothing without a run.
  Future<void> follow(List<LibraryChordsSong> songs);

  Future<void> setOnlyWhileCharging(bool onlyWhileCharging);

  /// False while the AI features are off: the run waits.
  Future<void> setAllowed(bool isAllowed);

  /// Songs that are done keep their chords.
  Future<void> stop();

  /// The files of these songs changed: work on their chords starts again, also for a song the user
  /// opened. [isSoundSame] false: nothing from the old files is kept.
  Future<void> songFilesChanged(List<int> mediaStoreIds, {required bool isSoundSame});

  /// Up to [maxCount] results, oldest first.
  Future<List<LibraryChordsResult>> takeResults(int maxCount);

  Future<void> confirmResults(List<int> mediaStoreIds);
}
