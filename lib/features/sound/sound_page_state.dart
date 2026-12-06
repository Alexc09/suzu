import 'package:flutter/foundation.dart';

import '../../platform/models.dart';

/// Simple (presets, Bass, Treble) or Advanced (points, preamp).
enum SoundView { simple, advanced }

/// What the Sound page shows.
@immutable
class SoundPageState {
  const SoundPageState({
    required this.sound,
    required this.selectedOutputId,
    this.view = SoundView.simple,
    this.selectedPointIndex,
    this.newDeviceNoticeId,
  });

  static const SoundPageState loading = SoundPageState(sound: null, selectedOutputId: null);

  /// Every output and the one playing; null until read.
  final SoundState? sound;

  /// The output whose settings the page shows and edits.
  final String? selectedOutputId;
  final SoundView view;

  /// The Advanced point whose detail card shows.
  final int? selectedPointIndex;

  /// A device that just connected for the first time; the page announces it once.
  final String? newDeviceNoticeId;

  SoundOutput? get selectedOutput {
    final id = selectedOutputId;
    return id == null ? null : sound?.outputById(id);
  }

  bool get isSelectedPlaying =>
      selectedOutputId != null && selectedOutputId == sound?.activeOutputId;

  EqPoint? get selectedPoint {
    final index = selectedPointIndex;
    final points = selectedOutput?.sound.points;
    return index == null || points == null || index >= points.length ? null : points[index];
  }

  SoundPageState copyWith({
    SoundState? sound,
    String? selectedOutputId,
    SoundView? view,
    int? Function()? selectedPointIndex,
    String? Function()? newDeviceNoticeId,
  }) => SoundPageState(
    sound: sound ?? this.sound,
    selectedOutputId: selectedOutputId ?? this.selectedOutputId,
    view: view ?? this.view,
    selectedPointIndex: selectedPointIndex == null ? this.selectedPointIndex : selectedPointIndex(),
    newDeviceNoticeId: newDeviceNoticeId == null ? this.newDeviceNoticeId : newDeviceNoticeId(),
  );

  @override
  bool operator ==(Object other) =>
      other is SoundPageState &&
      other.sound == sound &&
      other.selectedOutputId == selectedOutputId &&
      other.view == view &&
      other.selectedPointIndex == selectedPointIndex &&
      other.newDeviceNoticeId == newDeviceNoticeId;

  @override
  int get hashCode =>
      Object.hash(sound, selectedOutputId, view, selectedPointIndex, newDeviceNoticeId);
}

/// What Undo puts back: an output's settings before a change (or before it was forgotten).
@immutable
class SoundUndo {
  const SoundUndo(this.before);

  final SoundOutput before;
}
