import 'package:flutter/foundation.dart';

import '../../../platform/models.dart' show ChordModel;

enum ChordWorkStage {
  /// The chords are saved.
  ready,
  running,

  /// Detailed only: another song is worked on. Fast goes before it.
  waiting,
  failed,

  /// By the user. Starts again only when the user asks.
  stopped,

  /// Not there and not asked for.
  missing;

  bool get isActive => this == running || this == waiting;
}

/// Where one model's chords of a song stand.
typedef ChordWork = ({ChordWorkStage stage, double progress});

const ChordWork noChordWork = (stage: ChordWorkStage.missing, progress: 0);

/// Which chords a song shows, and what can be said about the others.
@immutable
class SongChordChoice {
  const SongChordChoice({required this.wanted, required this.fast, required this.detailed});

  /// The song's own pick, otherwise Detailed when that is there, otherwise the setting.
  final ChordModel wanted;
  final ChordWork fast;
  final ChordWork detailed;

  ChordWork workOf(ChordModel model) => switch (model) {
    ChordModel.fast => fast,
    ChordModel.detailed => detailed,
  };

  /// The chords on screen: the wanted ones, otherwise the others. Null: the song has none yet.
  ChordModel? get shown => [
    wanted,
    ...ChordModel.values,
  ].where((model) => workOf(model).stage == ChordWorkStage.ready).firstOrNull;

  /// What picks stand for: a model counts as picked once it is there or asked for.
  ChordModel get picked => switch (workOf(wanted).stage) {
    ChordWorkStage.running || ChordWorkStage.waiting || ChordWorkStage.failed => wanted,
    ChordWorkStage.ready || ChordWorkStage.stopped || ChordWorkStage.missing => shown ?? wanted,
  };

  /// What to say about [model]. Work that goes on shows also when the model is not wanted (Detailed
  /// while Fast is picked). Not wanted, not there and not at work is missing, whatever happened
  /// before.
  ChordWork shownWorkOf(ChordModel model) {
    final work = workOf(model);
    final isShown = work.stage == ChordWorkStage.ready || work.stage.isActive || wanted == model;
    return isShown ? work : noChordWork;
  }

  /// The model a song without chords waits for: one that is at work, otherwise the wanted one.
  ChordModel get awaited => [
    wanted,
    ...ChordModel.values,
  ].firstWhere((model) => workOf(model).stage.isActive, orElse: () => wanted);

  /// "Use Fast for this song" on a song that waits for its detailed chords. Not after Fast failed:
  /// the wait goes on, because Detailed is still coming.
  bool get canUseFast => fast.stage != ChordWorkStage.failed;

  /// The model that "Try again" runs for a song without chords: the wanted one, but Detailed when
  /// both failed (Fast failed while Detailed was still coming).
  ChordModel get retried =>
      fast.stage == ChordWorkStage.failed && detailed.stage == ChordWorkStage.failed
      ? ChordModel.detailed
      : wanted;

  /// What starts when the user opens the chords: the wanted model, and only that one. After a failure
  /// only "Try again" starts it, after Stop only the user's press. A song with only detailed chords keeps them while Fast is the setting.
  ChordModel? get startsOnOpening {
    final isUseful = shown == null || wanted == ChordModel.detailed;
    return isUseful && workOf(awaited).stage == ChordWorkStage.missing ? wanted : null;
  }

  @override
  bool operator ==(Object other) =>
      other is SongChordChoice &&
      other.wanted == wanted &&
      other.fast == fast &&
      other.detailed == detailed;

  @override
  int get hashCode => Object.hash(wanted, fast, detailed);
}

/// The small addition: 0.29 × 100 is a little under 29.
int chordPercent(ChordWork work) => (work.progress * 100 + 0.001).floor();
