import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/chords/chord_timeline.dart';
import '../../../data/chords/chords_repository.dart';
import '../../../data/chords/chords_settings.dart';
import '../../../platform/models.dart' show ChordModel, SongChords;
import '../now_playing_view_model.dart';
import 'chord_analysis_controller.dart';
import 'song_chord_choice.dart';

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

/// The saved chords of a song for one model; null when there are none.
final _savedChordsProvider = StreamProvider.autoDispose.family<SongChords?, ChordJob>((
  ref,
  job,
) async* {
  final durationMs = await ref.watch(
    nowPlayingSongProvider(job.songId).selectAsync((details) => details.song.durationMs),
  );
  yield* ref
      .watch(chordsRepositoryProvider)
      .watchChords(job.songId, job.model, songDurationMs: durationMs);
});

final _pickProvider = StreamProvider.autoDispose.family<ChordModel?, int>(
  (ref, songId) => ref.watch(chordsRepositoryProvider).watchPick(songId),
);

/// Null while it is not known whether there are saved chords.
final _workProvider = Provider.autoDispose.family<ChordWork?, ChordJob>((ref, job) {
  final saved = ref.watch(_savedChordsProvider(job));
  if (saved.value != null) return (stage: ChordWorkStage.ready, progress: 1);
  final durationMs = ref.watch(
    nowPlayingSongProvider(job.songId).select((details) => details.value?.song.durationMs),
  );
  final isWaiting = ref.watch(chordAnalysisProvider.select((jobs) => isChordJobWaiting(jobs, job)));
  return switch (ref.watch(chordAnalysisProvider.select((jobs) => jobs[job]))) {
    ChordJobRunning(:final progress) => (
      stage: isWaiting ? ChordWorkStage.waiting : ChordWorkStage.running,
      progress: progress,
    ),
    ChordJobFailed() => (stage: ChordWorkStage.failed, progress: 0),
    // Until the saved chords are read, so "not analysed" does not flash up.
    ChordJobSaved(:final songDurationMs) when songDurationMs == durationMs => (
      stage: ChordWorkStage.running,
      progress: 1,
    ),
    ChordJobSaved() || null when saved.isLoading => null,
    ChordJobSaved() ||
    null => saved.hasError ? (stage: ChordWorkStage.failed, progress: 0) : noChordWork,
  };
});

/// Fast or Detailed for one song; null while the saved chords are being read.
final songChordChoiceProvider = Provider.autoDispose.family<SongChordChoice?, int>((ref, songId) {
  final setting = ref.watch(chordsSettingsProvider.select((settings) => settings.model));
  final pick = ref.watch(_pickProvider(songId));
  final fast = ref.watch(_workProvider((songId: songId, model: ChordModel.fast)));
  final detailed = ref.watch(_workProvider((songId: songId, model: ChordModel.detailed)));
  if (fast == null || detailed == null || (pick.isLoading && !pick.hasValue)) return null;
  return SongChordChoice(wanted: pick.value ?? setting, fast: fast, detailed: detailed);
});

/// The chords on the song's beats. Apart from [chordsViewProvider], so that progress of a later
/// analysis does not lay them out again.
final _timelineProvider = Provider.autoDispose.family<ChordsViewState?, ChordJob>((ref, job) {
  final chords = ref.watch(_savedChordsProvider(job).select((saved) => saved.value));
  final durationMs = ref.watch(
    nowPlayingSongProvider(job.songId).select((details) => details.value?.song.durationMs),
  );
  if (chords == null || durationMs == null) return null;
  final timeline = ChordTimeline.of(chords, Duration(milliseconds: durationMs));
  return timeline == null ? const NoChordsDetected() : ChordsReady(timeline);
});

/// Null while the saved chords are being read.
final chordsViewProvider = Provider.autoDispose.family<ChordsViewState?, int>((ref, songId) {
  final choice = ref.watch(songChordChoiceProvider(songId));
  if (choice == null) return null;
  if (choice.shown case final model?) {
    return ref.watch(_timelineProvider((songId: songId, model: model)));
  }
  final work = choice.firstWork;
  return switch (work.stage) {
    ChordWorkStage.running || ChordWorkStage.waiting => ChordsAnalysing(work.progress),
    ChordWorkStage.failed => const ChordsFailed(),
    ChordWorkStage.ready || ChordWorkStage.missing => const ChordsNotAnalysed(),
  };
});

/// The chords for "With chords" in the lyrics; null while the song has none or chords are off.
final lyricsChordsProvider = Provider.autoDispose.family<ChordTimeline?, int>((ref, songId) {
  if (!ref.watch(chordsSettingsProvider.select((settings) => settings.isOn))) return null;
  return switch (ref.watch(chordsViewProvider(songId))) {
    ChordsReady(:final timeline) => timeline,
    _ => null,
  };
});

/// What the user's presses do to one song's chords.
class SongChordActions {
  SongChordActions(this._ref);

  final Ref _ref;

  ChordAnalysisController get _analysis => _ref.read(chordAnalysisProvider.notifier);

  /// For the button Chords: starts the analysis of a song that has no saved chords yet. A song whose
  /// analysis failed keeps its "Try again".
  Future<void> analyseNew(int songId) async {
    final choice = await _choiceOf(songId);
    if (choice == null || choice.shown != null) return;
    if (choice.firstWork.stage == ChordWorkStage.missing) await _analyseFirst(songId, choice);
  }

  /// "Analyse song" and "Try again" of a song without chords.
  Future<void> analyse(int songId) async {
    final choice = await _choiceOf(songId);
    if (choice != null && choice.shown == null) await _analyseFirst(songId, choice);
  }

  Future<void> _analyseFirst(int songId, SongChordChoice choice) =>
      _analysis.analyse(songId, firstAnalysisModel(choice.wanted));

  /// For this song only, and remembered for it. Chords that are not there yet are worked out; Fast
  /// stops the detailed work.
  Future<void> pick(int songId, ChordModel model) async {
    await _ref.read(chordsRepositoryProvider).savePick(songId, model);
    if (!_ref.mounted) return;
    final ChordJob detailed = (songId: songId, model: ChordModel.detailed);
    if (model == ChordModel.fast && _ref.read(chordAnalysisProvider)[detailed] is ChordJobRunning) {
      await _analysis.stop(songId);
    }
    final choice = await _choiceOf(songId);
    // The last of several quick picks counts.
    if (choice == null || await _ref.read(chordsRepositoryProvider).pickOf(songId) != model) return;
    if (!_ref.mounted) return;
    switch (choice.workOf(model).stage) {
      case ChordWorkStage.missing || ChordWorkStage.failed:
        await _analysis.analyse(songId, model);
      case ChordWorkStage.ready || ChordWorkStage.running || ChordWorkStage.waiting:
        break;
    }
  }

  /// Waits until the saved chords are read. Null: they can't be, or the app closes.
  Future<SongChordChoice?> _choiceOf(int songId) async {
    final choice = _ref.listen(songChordChoiceProvider(songId), (_, _) {});
    try {
      await Future.wait([
        for (final model in ChordModel.values)
          _ref.read(_savedChordsProvider((songId: songId, model: model)).future),
        _ref.read(_pickProvider(songId).future),
      ]);
      return _ref.mounted ? choice.read() : null;
    } on Object catch (error, stack) {
      // The view says that it failed.
      debugPrint('Saved chords of song $songId: $error\n$stack');
      return null;
    } finally {
      choice.close();
    }
  }
}

final songChordActionsProvider = Provider<SongChordActions>(SongChordActions.new);
