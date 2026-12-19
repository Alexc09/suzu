import 'dart:async';

import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../data/settings/settings_providers.dart';
import '../../data/sound/autoeq_index.dart';
import '../../data/sound/sound_edits.dart';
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
  StreamSubscription<SoundState>? _events;
  final Set<String> _sendingIds = {};
  final Map<String, SoundOutput> _waiting = {};

  @override
  SoundPageState build() {
    _service = ref.watch(soundServiceProvider);
    _events = _service.states.listen(_onEngineState);
    ref.onDispose(() => _events?.cancel());
    unawaited(_load());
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
      selectedOutputId: read.activeOutputId,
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
    var selected = state.selectedOutputId;
    if (hasNewDevice || selected == previous.activeOutputId) selected = merged.activeOutputId;
    if (selected == null || merged.outputById(selected) == null) selected = merged.activeOutputId;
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
    unawaited(ref.read(soundViewStoreProvider).saveIsAdvanced(view == SoundView.advanced));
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

  SoundUndo? applyAutoEq(AutoEqModel model) =>
      _edit((s) => edits.applyAutoEq(s, model.id, model.filters));

  SoundUndo? removeAutoEq() => _edit(edits.removeAutoEq);

  void setLevelling(bool isOn) => _edit((s) => edits.setLevelling(s, isOn));

  void setTarget(double lufs) => _edit((s) => edits.setTarget(s, lufs));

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
    if (!ref.mounted) return SoundUndo(output);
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
    return SoundUndo(output);
  }

  /// Puts back the settings [undo] holds; a forgotten device comes back in its old place.
  Future<void> undo(SoundUndo undo) async {
    final before = undo.before;
    // Undo may come from a snackbar after the page closed: then only the engine is told.
    final wasForgotten = ref.mounted && state.sound?.outputById(before.id) == null;
    if (ref.mounted && !wasForgotten) {
      _replace(before.copyWith(isNew: false));
      state = state.copyWith(selectedOutputId: before.id, selectedPointIndex: () => null);
    }
    await _save(before);
    if (wasForgotten && ref.mounted) {
      await _reload();
      if (ref.mounted) selectOutput(before.id);
    }
  }

  SoundUndo? _edit(OutputSound Function(OutputSound) change, {String? outputId}) {
    final output = state.sound?.outputById(outputId ?? state.selectedOutputId ?? '');
    if (output == null) return null;
    final changed = output.copyWith(sound: change(output.sound), isNew: false);
    if (changed == output) return null;
    _replace(changed);
    unawaited(_save(changed));
    return SoundUndo(output);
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

  Future<void> _save(SoundOutput output) async {
    if (_sendingIds.contains(output.id)) {
      _waiting[output.id] = output;
      return;
    }
    _sendingIds.add(output.id);
    try {
      for (SoundOutput? next = output; next != null; next = _waiting.remove(output.id)) {
        await _service.save(next);
      }
    } on PlatformException {
      _waiting.remove(output.id);
      _sendingIds.remove(output.id);
      // The engine kept its own settings: show those.
      await _reload();
    } finally {
      _sendingIds.remove(output.id);
    }
  }

  Future<void> _reload() async {
    final read = await _service.read();
    if (!ref.mounted) return;
    var selected = state.selectedOutputId;
    if (selected == null || read.outputById(selected) == null) selected = read.activeOutputId;
    state = state.copyWith(sound: read, selectedOutputId: selected);
  }
}

final soundViewModelProvider = NotifierProvider.autoDispose<SoundViewModel, SoundPageState>(
  SoundViewModel.new,
);
