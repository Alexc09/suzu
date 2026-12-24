import 'dart:math';

import '../../platform/library_chords_service.dart';
import '../../platform/models.dart' show ChordModel;
import '../config/tuning.dart';
import '../queries/library_chords_queries.dart';

/// What a run with one model would do.
typedef LibraryChordsPlan = ({
  List<LibraryChordsSong> songs,

  /// Songs that have chords of that kind already, the long ones too.
  int readyCount,

  /// Songs without chords that no run takes: over the longest length, and those without a length or
  /// on which the app ended.
  int tooLongCount,
  int unreadableCount,
});

/// The songs that have no chords of [model] yet (null: of no kind), and how many are left out.
LibraryChordsPlan libraryChordsPlanOf(
  List<SongWithChordModels> songs,
  ChordModel? model, {
  required LibraryChordsTuning tuning,
  Set<int> givenUpIds = const {},
}) {
  // In whole seconds, as the app shows lengths: "1:00:00" is not over an hour.
  final longestSeconds = tuning.longestSongMinutes * Duration.secondsPerMinute;
  final wanted = <LibraryChordsSong>[];
  var readyCount = 0;
  var tooLongCount = 0;
  var unreadableCount = 0;
  for (final song in songs) {
    if (model == null ? song.models.isNotEmpty : song.models.contains(model)) {
      readyCount++;
    } else if (song.durationMs ~/ Duration.millisecondsPerSecond > longestSeconds) {
      tooLongCount++;
    } else if (song.durationMs <= 0 || givenUpIds.contains(song.mediaStoreId)) {
      unreadableCount++;
    } else {
      wanted.add((mediaStoreId: song.mediaStoreId, durationMs: song.durationMs));
    }
  }
  return (
    songs: wanted,
    readyCount: readyCount,
    tooLongCount: tooLongCount,
    unreadableCount: unreadableCount,
  );
}

/// From here on the screen says one minute.
const _aboutAMinute = 0.75;

/// About how long [songs] take, in minutes rounded for the screen: 0 = clearly less than one, so
/// that the sum fits the rounded seconds of [libraryChordsSecondsPerSong]. With the phone's own
/// speed once it has measured it.
int libraryChordsMinutes(
  List<LibraryChordsSong> songs,
  ChordModel model, {
  required LibraryChordsTuning tuning,
  required Map<ChordModel, double> workPerMusic,
}) {
  final work = _workOf(songs, model, tuning: tuning, workPerMusic: workPerMusic);
  final minutes = work / Duration.millisecondsPerMinute;
  if (minutes < _aboutAMinute) return 0;
  if (minutes < 1) return 1;
  final step = switch (minutes) {
    < 10 => 1,
    < Duration.minutesPerHour => 5,
    < 10 * Duration.minutesPerHour => 10,
    _ => Duration.minutesPerHour,
  };
  return (minutes / step).round() * step;
}

/// About how many seconds one of [songs] takes; at least 1.
int libraryChordsSecondsPerSong(
  List<LibraryChordsSong> songs,
  ChordModel model, {
  required LibraryChordsTuning tuning,
  required Map<ChordModel, double> workPerMusic,
}) {
  if (songs.isEmpty) return 1;
  final work = _workOf(songs, model, tuning: tuning, workPerMusic: workPerMusic);
  return max(1, (work / songs.length / Duration.millisecondsPerSecond).round());
}

double _workOf(
  List<LibraryChordsSong> songs,
  ChordModel model, {
  required LibraryChordsTuning tuning,
  required Map<ChordModel, double> workPerMusic,
}) {
  final speed =
      workPerMusic[model] ??
      switch (model) {
        ChordModel.fast => tuning.fastWorkPerMusic,
        ChordModel.detailed => tuning.detailedWorkPerMusic,
      };
  return songs.fold(0, (sum, song) => sum + song.durationMs) * speed;
}
