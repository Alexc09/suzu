import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/chords/chord_timeline.dart';
import '../../../data/chords/chords_repository.dart';
import '../../../data/chords/chords_settings.dart';
import '../../../data/chords/long_song_chords.dart';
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
  const ChordsNotAnalysed({this.stopped});

  /// The model that the user stopped.
  final ChordModel? stopped;

  @override
  bool operator ==(Object other) => other is ChordsNotAnalysed && other.stopped == stopped;

  @override
  int get hashCode => stopped.hashCode;
}

final class ChordsAnalysing extends ChordsViewState {
  const ChordsAnalysing(
    this.progress, {
    this.model = ChordModel.fast,
    this.isWaiting = false,
    this.canUseFast = true,
  });

  /// 0 to 1.
  final double progress;
  final ChordModel model;

  /// Another song is worked on.
  final bool isWaiting;

  /// Detailed only: "Use Fast for this song" shows.
  final bool canUseFast;

  @override
  bool operator ==(Object other) =>
      other is ChordsAnalysing &&
      other.progress == progress &&
      other.model == model &&
      other.isWaiting == isWaiting &&
      other.canUseFast == canUseFast;

  @override
  int get hashCode => Object.hash(progress, model, isWaiting, canUseFast);
}

final class ChordsFailed extends ChordsViewState {
  const ChordsFailed({this.model = ChordModel.fast, this.canUseFast = true});

  /// What "Try again" runs.
  final ChordModel model;

  /// Detailed only: "Use Fast for this song" shows.
  final bool canUseFast;

  @override
  bool operator ==(Object other) =>
      other is ChordsFailed && other.model == model && other.canUseFast == canUseFast;

  @override
  int get hashCode => Object.hash(model, canUseFast);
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
    songRowProvider(job.songId).selectAsync((song) => song.durationMs),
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
    songRowProvider(job.songId).select((song) => song.value?.durationMs),
  );
  final isWaiting = ref.watch(chordAnalysisProvider.select((jobs) => isChordJobWaiting(jobs, job)));
  return switch (ref.watch(chordAnalysisProvider.select((jobs) => jobs[job]))) {
    ChordJobRunning(:final progress) => (
      stage: isWaiting && job.model == ChordModel.detailed
          ? ChordWorkStage.waiting
          : ChordWorkStage.running,
      progress: progress,
    ),
    ChordJobFailed() => (stage: ChordWorkStage.failed, progress: 0),
    ChordJobStopped() => (stage: ChordWorkStage.stopped, progress: 0),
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

/// How long an analysis still takes; null while that is not known.
final chordTimeLeftProvider = Provider.autoDispose.family<Duration?, ChordJob>(
  (ref, job) => ref.watch(
    chordAnalysisProvider.select(
      (jobs) => switch (jobs[job]) {
        ChordJobRunning(:final timeLeft) => timeLeft,
        ChordJobSaved() => Duration.zero,
        _ => null,
      },
    ),
  ),
);

/// Fast or Detailed for one song; null while the saved chords are being read. Without a pick of its own
/// a song shows its detailed chords once it has them, also while Fast is the setting (user, 2026-12-30).
final songChordChoiceProvider = Provider.autoDispose.family<SongChordChoice?, int>((ref, songId) {
  final setting = ref.watch(chordsSettingsProvider.select((settings) => settings.model));
  final pick = ref.watch(_pickProvider(songId));
  final fast = ref.watch(_workProvider((songId: songId, model: ChordModel.fast)));
  final detailed = ref.watch(_workProvider((songId: songId, model: ChordModel.detailed)));
  if (fast == null || detailed == null || (pick.isLoading && !pick.hasValue)) return null;
  final usual = detailed.stage == ChordWorkStage.ready ? ChordModel.detailed : setting;
  return SongChordChoice(wanted: pick.value ?? usual, fast: fast, detailed: detailed);
});

/// One model's chords on the song's beats; null while there are none. Apart from [chordsViewProvider], so
/// that progress of a later analysis does not lay them out again.
final chordTimelineProvider = Provider.autoDispose.family<ChordsViewState?, ChordJob>((ref, job) {
  final chords = ref.watch(_savedChordsProvider(job).select((saved) => saved.value));
  final durationMs = ref.watch(
    songRowProvider(job.songId).select((song) => song.value?.durationMs),
  );
  if (chords == null || durationMs == null) return null;
  final length = Duration(milliseconds: durationMs);
  if (isLongSong(chords, length)) return ref.watch(_longTimelineProvider(job)).value;
  return _laidOut(ChordTimeline.of(chords, length));
});

/// For [chordTimelineProvider], without holding up the screen.
final _longTimelineProvider = FutureProvider.autoDispose.family<ChordsViewState, ChordJob>((
  ref,
  job,
) async {
  final chords = ref.watch(_savedChordsProvider(job).select((saved) => saved.value));
  final durationMs = ref.watch(
    songRowProvider(job.songId).select((song) => song.value?.durationMs),
  );
  return _laidOut(await timelineInBackground(chords!, Duration(milliseconds: durationMs!)));
});

ChordsViewState _laidOut(ChordTimeline? timeline) =>
    timeline == null ? const NoChordsDetected() : ChordsReady(timeline);

/// Null while the saved chords are being read.
final chordsViewProvider = Provider.autoDispose.family<ChordsViewState?, int>((ref, songId) {
  final choice = ref.watch(songChordChoiceProvider(songId));
  if (choice == null) return null;
  if (choice.shown case final model?) {
    return ref.watch(chordTimelineProvider((songId: songId, model: model)));
  }
  final model = choice.awaited;
  final work = choice.workOf(model);
  return switch (work.stage) {
    ChordWorkStage.running || ChordWorkStage.waiting => ChordsAnalysing(
      work.progress,
      model: model,
      isWaiting: work.stage == ChordWorkStage.waiting,
      canUseFast: choice.canUseFast,
    ),
    ChordWorkStage.failed => ChordsFailed(model: choice.retried, canUseFast: choice.canUseFast),
    ChordWorkStage.stopped => ChordsNotAnalysed(stopped: model),
    ChordWorkStage.ready || ChordWorkStage.missing => const ChordsNotAnalysed(),
  };
});

/// The models whose chords the song has: the one on screen, and the other one when that is there too.
typedef ChordKinds = ({ChordModel? shown, ChordModel? other});

final songChordKindsProvider = Provider.autoDispose.family<ChordKinds, int>(
  (ref, songId) => ref.watch(
    songChordChoiceProvider(songId).select((choice) {
      final shown = choice?.shown;
      final other = shown == null
          ? null
          : ChordModel.values.firstWhereOrNull(
              (model) => model != shown && choice!.workOf(model).stage == ChordWorkStage.ready,
            );
      return (shown: shown, other: other);
    }),
  ),
);

/// The chords for "With chords" in the lyrics; null while the song has none.
final lyricsChordsProvider = Provider.autoDispose.family<ChordTimeline?, int>((ref, songId) {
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

  /// The user presses Chords.
  Future<void> open(int songId) async {
    final model = (await _choiceOf(songId))?.startsOnOpening;
    if (model != null) await _analysis.analyse(songId, model);
  }

  /// Back from Settings: a song that has no chords waits for the user, as before.
  Future<void> returnFromSettings(int songId) async {
    final choice = await _choiceOf(songId);
    if (choice?.shown == null) return;
    if (choice!.startsOnOpening case final model?) await _analysis.analyse(songId, model);
  }

  /// "Analyse song" and "Try again" of a song without chords: [model], otherwise the wanted one.
  Future<void> analyse(int songId, [ChordModel? model]) async {
    final choice = await _choiceOf(songId);
    if (choice != null && choice.shown == null) {
      await _analysis.analyse(songId, model ?? choice.wanted);
    }
  }

  /// For this song only, and remembered for it. Chords that are not there yet are worked out. Work on
  /// the other model goes on and is saved, so picking it again later does not start it again.
  Future<void> pick(int songId, ChordModel model) async {
    await _ref.read(chordsRepositoryProvider).savePick(songId, model);
    if (!_ref.mounted) return;
    final choice = await _choiceOf(songId);
    // The last of several quick picks counts.
    if (choice == null || await _ref.read(chordsRepositoryProvider).pickOf(songId) != model) return;
    if (!_ref.mounted) return;
    switch (choice.workOf(model).stage) {
      case ChordWorkStage.missing || ChordWorkStage.failed || ChordWorkStage.stopped:
        await _analysis.analyse(songId, model);
      case ChordWorkStage.ready || ChordWorkStage.running || ChordWorkStage.waiting:
        break;
    }
  }

  /// "Stop". A song that shows its Fast chords keeps them as its pick, so opening it another day does
  /// not start Detailed again.
  Future<void> stop(int songId) async {
    await _analysis.stop(songId);
    if (!_ref.mounted) return;
    final choice = await _choiceOf(songId);
    if (choice?.wanted == ChordModel.detailed && choice?.shown == ChordModel.fast) {
      await _ref.read(chordsRepositoryProvider).savePick(songId, ChordModel.fast);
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
