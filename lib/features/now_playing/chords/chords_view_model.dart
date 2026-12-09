import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/chords/chord_timeline.dart';
import '../../../data/chords/chords_repository.dart';
import '../../../data/chords/chords_settings.dart';
import '../../../platform/models.dart' show SongChords;
import '../now_playing_view_model.dart';
import 'chord_analysis_controller.dart';

/// What the chords view of one song shows.
@immutable
sealed class ChordsViewState {
  const ChordsViewState();
}

/// "This song isn’t analysed yet".
final class ChordsNotAnalysed extends ChordsViewState {
  const ChordsNotAnalysed();
}

final class ChordsAnalysing extends ChordsViewState {
  const ChordsAnalysing(this.progress);

  /// 0 to 1.
  final double progress;

  @override
  bool operator ==(Object other) => other is ChordsAnalysing && other.progress == progress;

  @override
  int get hashCode => progress.hashCode;
}

final class ChordsFailed extends ChordsViewState {
  const ChordsFailed();
}

/// "No chords detected".
final class NoChordsDetected extends ChordsViewState {
  const NoChordsDetected();
}

final class ChordsReady extends ChordsViewState {
  const ChordsReady(this.timeline);

  final ChordTimeline timeline;
}

/// The saved chords of a song for the model picked now; null when there are none.
final _savedChordsProvider = StreamProvider.autoDispose.family<SongChords?, int>((
  ref,
  songId,
) async* {
  final model = ref.watch(chordsSettingsProvider.select((settings) => settings.model));
  final durationMs = await ref.watch(
    nowPlayingSongProvider(songId).selectAsync((details) => details.song.durationMs),
  );
  yield* ref.watch(chordsRepositoryProvider).watchChords(songId, model, songDurationMs: durationMs);
});

/// The chords on the song's beats. Apart from [chordsViewProvider], so that progress of a later
/// analysis does not lay them out again.
final _timelineProvider = FutureProvider.autoDispose.family<ChordsViewState?, int>((
  ref,
  songId,
) async {
  final chords = await ref.watch(_savedChordsProvider(songId).future);
  if (chords == null) return null;
  final durationMs = await ref.watch(
    nowPlayingSongProvider(songId).selectAsync((details) => details.song.durationMs),
  );
  final timeline = ChordTimeline.of(chords, Duration(milliseconds: durationMs));
  return timeline == null ? const NoChordsDetected() : ChordsReady(timeline);
});

/// Null while the saved chords are being read.
final chordsViewProvider = Provider.autoDispose.family<ChordsViewState?, int>((ref, songId) {
  final model = ref.watch(chordsSettingsProvider.select((settings) => settings.model));
  final job = ref.watch(
    chordAnalysisProvider.select((jobs) => jobs[(songId: songId, model: model)]),
  );
  final saved = ref.watch(_timelineProvider(songId));
  if (saved.value case final shown?) return shown;
  final durationMs = ref.watch(
    nowPlayingSongProvider(songId).select((details) => details.value?.song.durationMs),
  );
  return switch (job) {
    ChordJobRunning(:final progress) => ChordsAnalysing(progress),
    ChordJobFailed() => const ChordsFailed(),
    // Until the saved chords are read, so "not analysed" does not flash up.
    ChordJobSaved(:final songDurationMs) when songDurationMs == durationMs => const ChordsAnalysing(
      1,
    ),
    ChordJobSaved() || null when saved.isLoading => null,
    ChordJobSaved() || null => saved.hasError ? const ChordsFailed() : const ChordsNotAnalysed(),
  };
});
