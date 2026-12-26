import 'dart:async';

import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/save_quietly.dart';
import '../../data/providers.dart';
import '../../data/settings/settings_providers.dart';
import '../../data/sound/autoeq_index.dart';
import '../../data/sound/sound_edits.dart';
import '../../data/sound/sound_saves.dart';
import '../../platform/models.dart';
import '../../platform/providers.dart';
import '../../platform/sound_service.dart';
import 'sound_page_state.dart';

export 'sound_page_state.dart';

/// The Sound page (spec §4.18): reads every output's settings from the sound engine, edits the
/// chosen output and sends each change in one call. It opens on the output that plays now.
///
/// Saves of one output never pile up: while one is on its way, only the newest waiting change
/// is kept and sent after it (a dragged point moves many times a second).
class SoundViewModel extends Notifier<SoundPageState> {
  late SoundService _service;
  late SoundSaves _saves;
  StreamSubscription<SoundState>? _events;
  late Future<void> _loading;
  final Set<String> _sendingIds = {};
  final Map<String, SoundOutput> _waiting = {};

  @override
  SoundPageState build() {
    _service = ref.watch(soundServiceProvider);
    _saves = ref.read(soundSavesProvider.notifier);
    _events = _service.states.listen(_onEngineState);
    ref.onDispose(() => _events?.cancel());
    _loading = _load();
    return SoundPageState.loading;
  }

  SoundEdits get edits => SoundEdits(ref.read(tuningProvider).sound);

  Future<void> _load() async {
    final read = await _service.read();
    final isAdvanced = await ref.read(soundViewStoreProvider).readIsAdvanced();
    if (!ref.mounted) return;
    final active = read.activeOutput;
    state = SoundPageState(
      sound: read,
      selectedOutputId: SoundPageState.shownOutputId(read, read.activeOutputId),
      view: isAdvanced ? SoundView.advanced : SoundView.simple,
      newDeviceNoticeId: active != null && active.isNew ? active.id : null,
    );
  }

  void _onEngineState(SoundState next) {
    final previous = state.sound;
    if (previous == null) {
      unawaited(_load());
      return;
    }
    // A change still on its way to the engine wins over the engine's older copy.
    final merged = SoundState(
      activeOutputId: next.activeOutputId,
      outputs: [
        for (final output in next.outputs)
          _sendingIds.contains(output.id) ? previous.outputById(output.id) ?? output : output,
      ],
    );
    final active = merged.activeOutput;
    final hasNewDevice =
        active != null && active.isNew && previous.activeOutputId != merged.activeOutputId;
    final isFollowing =
        previous.activeOutput == null || state.selectedOutputId == previous.activeOutputId;
    final selected = SoundPageState.shownOutputId(
      merged,
      hasNewDevice || isFollowing ? merged.activeOutputId : state.selectedOutputId,
    );
    state = SoundPageState(
      sound: merged,
      selectedOutputId: selected,
      view: state.view,
      selectedPointIndex: selected == state.selectedOutputId ? state.selectedPointIndex : null,
      newDeviceNoticeId: hasNewDevice ? active.id : state.newDeviceNoticeId,
    );
  }

  /// The page showed the new-device message.
  void noticeShown() => state = state.copyWith(newDeviceNoticeId: () => null);

  void selectOutput(String outputId) {
    if (outputId == state.selectedOutputId) return;
    state = state.copyWith(selectedOutputId: outputId, selectedPointIndex: () => null);
  }

  /// Also kept for the next visit (review R2-E09).
  void setView(SoundView view) {
    state = state.copyWith(view: view, selectedPointIndex: () => null);
    final store = ref.read(soundViewStoreProvider);
    unawaited(saveQuietly('the view', () => store.saveIsAdvanced(view == SoundView.advanced)));
  }

  void selectPoint(int? index) => state = state.copyWith(selectedPointIndex: () => index);

  // ---- edits of the chosen output: each one is one save ----

  void setEqOn(bool isOn) => _edit((s) => edits.setEqOn(s, isOn));

  SoundUndo? choosePreset(String presetId) => _edit((s) => edits.choosePreset(s, presetId));

  void setBass(double db) => _edit((s) => edits.setBass(s, db));

  void setTreble(double db) => _edit((s) => edits.setTreble(s, db));

  /// False when the output already has the most points.
  bool addPoint(double frequencyHz, double gainDb) {
    final sound = state.selectedOutput?.sound;
    if (sound == null || !edits.canAddPoint(sound)) return false;
    _edit((s) => edits.addPoint(s, frequencyHz, gainDb));
    state = state.copyWith(selectedPointIndex: () => sound.points.length);
    return true;
  }

  void movePoint(int index, double frequencyHz, double gainDb) =>
      _edit((s) => edits.movePoint(s, index, frequencyHz, gainDb));

  void setPointQ(int index, double q) => _edit((s) => edits.setPointQ(s, index, q));

  SoundUndo? removePoint(int index) {
    final undo = _edit((s) => edits.removePoint(s, index));
    state = state.copyWith(selectedPointIndex: () => null);
    return undo;
  }

  void setPreamp(double db) => _edit((s) => edits.setPreamp(s, db));

  void togglePreampAuto() => _edit(edits.togglePreampAuto);

  /// Null when nothing clips.
  SoundUndo? lowerPreamp() {
    final sound = state.selectedOutput?.sound;
    if (sound == null || edits.lowerPreamp(sound) == null) return null;
    return _edit((s) => edits.lowerPreamp(s) ?? s);
  }

  /// For [outputId], which may no longer be the selected one: the list of models was open meanwhile.
  SoundUndo? applyAutoEq(AutoEqModel model, {required String outputId}) =>
      _edit((s) => edits.applyAutoEq(s, model.id, model.filters), outputId: outputId);

  SoundUndo? removeAutoEq() => _edit(edits.removeAutoEq);

  void setLevelling(bool isOn) => _edit((s) => edits.setLevelling(s, isOn));

  void setTarget(double lufs) => _edit((s) => edits.setTarget(s, lufs));

  void setSoftening(bool isOn) => _edit((s) => edits.setSoftening(s, isOn));

  // ---- whole outputs ----

  /// Back to the output's starting settings.
  SoundUndo? resetOutput(String outputId) {
    selectOutput(outputId);
    return _edit((s) {
      final output = state.sound!.outputById(outputId)!;
      return edits.defaultsFor(output);
    }, outputId: outputId);
  }

  /// [toId] gets [fromId]'s equalizer, headphone correction and levelling.
  SoundUndo? copySettings({required String fromId, required String toId}) {
    final from = state.sound?.outputById(fromId);
    if (from == null) return null;
    selectOutput(toId);
    return _edit((_) => from.sound, outputId: toId);
  }

  /// Forgets a Bluetooth or other device. Null when the engine refused (it plays now).
  Future<SoundUndo?> forgetOutput(String outputId) async {
    final sound = state.sound;
    final output = sound?.outputById(outputId);
    if (sound == null || output == null) return null;
    try {
      await _service.forget(outputId);
    } on PlatformException {
      await _reload();
      return null;
    }
    final undo = SoundUndo(output);
    if (!ref.mounted) return undo;
    final current = state.sound!;
    state = state.copyWith(
      sound: SoundState(
        activeOutputId: current.activeOutputId,
        outputs: [...current.outputs.where((o) => o.id != outputId)],
      ),
      selectedOutputId: state.selectedOutputId == outputId
          ? current.activeOutputId
          : state.selectedOutputId,
      selectedPointIndex: state.selectedOutputId == outputId ? () => null : null,
    );
    return undo;
  }

  /// Takes back only what [undo]'s own change did; a forgotten device comes back in its old place.
  /// The page can have been closed, and opened again, since that change: call it on the view model
  /// that is alive now, and keep that one alive until this is done.
  Future<void> undo(SoundUndo undo) async {
    await _loading;
    if (!ref.mounted) return;
    final SoundUndo(:before, :after) = undo;
    final now = state.sound?.outputById(before.id);
    final restored = now == null || after == null
        ? before
        : now.copyWith(
            sound: edits.takeBack(before: before.sound, after: after, now: now.sound),
          );
    if (now != null) {
      _replace(restored.copyWith(isNew: false));
      state = state.copyWith(selectedOutputId: before.id, selectedPointIndex: () => null);
    }
    await _save(restored);
    if (now == null && ref.mounted) {
      await _reload();
      if (ref.mounted) selectOutput(before.id);
    }
  }

  SoundUndo? _edit(OutputSound Function(OutputSound) change, {String? outputId}) {
    final output = state.sound?.outputById(outputId ?? state.selectedOutputId ?? '');
    if (output == null) return null;
    final changed = output.copyWith(sound: change(output.sound), isNew: false);
    if (changed == output) {
      if (_saves.isUnsaved(SoundSave.output)) unawaited(_save(output));
      return null;
    }
    _replace(changed);
    unawaited(_save(changed));
    return SoundUndo(output, after: changed.sound);
  }

  void _replace(SoundOutput output) {
    final sound = state.sound!;
    state = state.copyWith(
      sound: SoundState(
        activeOutputId: sound.activeOutputId,
        outputs: [for (final o in sound.outputs) o.id == output.id ? output : o],
      ),
    );
  }

  /// A change that can't be saved, as on a full phone, plays all the same and stays on the page.
  Future<void> _save(SoundOutput output) async {
    if (_sendingIds.contains(output.id)) {
      _waiting[output.id] = output;
      return;
    }
    _sendingIds.add(output.id);
    try {
      for (SoundOutput? next = output; next != null; next = _waiting.remove(output.id)) {
        try {
          await _service.save(next);
          _saves.worked(SoundSave.output);
        } on PlatformException catch (error) {
          _saves.failed(SoundSave.output, error);
        }
      }
    } finally {
      _sendingIds.remove(output.id);
    }
  }

  Future<void> _reload() async {
    final read = await _service.read();
    if (!ref.mounted) return;
    state = state.copyWith(
      sound: read,
      selectedOutputId: SoundPageState.shownOutputId(read, state.selectedOutputId),
    );
  }
}

final soundViewModelProvider = NotifierProvider.autoDispose<SoundViewModel, SoundPageState>(
  SoundViewModel.new,
);
