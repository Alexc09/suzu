import 'package:flutter/foundation.dart';

import '../../../platform/models.dart' show ChordModel;

/// The model of a song's first analysis: the one it wants, and no other. The one place of this rule.
ChordModel firstAnalysisModel(ChordModel wanted) => wanted;

enum ChordWorkStage {
  /// The chords are saved.
  ready,
  running,

  /// Another song is worked on.
  waiting,
  failed,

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

  /// The song's own pick, otherwise the setting.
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
    ChordWorkStage.ready || ChordWorkStage.missing => shown ?? wanted,
  };

  /// What to say about [model]. Not wanted and not there is missing, whatever happened before.
  ChordWork shownWorkOf(ChordModel model) {
    final work = workOf(model);
    return work.stage == ChordWorkStage.ready || wanted == model ? work : noChordWork;
  }

  /// The analysis a song without chords waits for.
  ChordWork get firstWork => [
    workOf(wanted),
    fast,
    detailed,
  ].firstWhere((work) => work.stage.isActive, orElse: () => workOf(wanted));

  @override
  bool operator ==(Object other) =>
      other is SongChordChoice &&
      other.wanted == wanted &&
      other.fast == fast &&
      other.detailed == detailed;

  @override
  int get hashCode => Object.hash(wanted, fast, detailed);
}
