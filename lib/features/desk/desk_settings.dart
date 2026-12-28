import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/save_quietly.dart';
import '../../data/settings/desk_settings_store.dart';
import '../../data/settings/settings_providers.dart';

/// The saved choices of the desk page. Read again after a restore, which replaces the store.
final deskSettingsProvider = AsyncNotifierProvider<DeskSettingsNotifier, DeskSettings>(
  DeskSettingsNotifier.new,
);

class DeskSettingsNotifier extends AsyncNotifier<DeskSettings> {
  @override
  Future<DeskSettings> build() => ref.watch(deskSettingsStoreProvider).read();

  DeskSettings get _current => state.value ?? const DeskSettings();

  /// Picked in the sheet. Throws, and changes nothing, when it can't be saved.
  Future<void> chooseScene(String sceneId) async {
    await ref.read(deskSettingsStoreProvider).saveScene(sceneId);
    state = AsyncData(_current.copyWith(sceneId: sceneId));
  }

  /// Throws, and changes nothing, when it can't be saved.
  Future<void> setDimsAtNight(bool dimsAtNight) async {
    await ref.read(deskSettingsStoreProvider).saveDimsAtNight(dimsAtNight);
    state = AsyncData(_current.copyWith(dimsAtNight: dimsAtNight));
  }

  /// By a swipe or an arrow key: the scene changes at once, and a failure to save it is not told.
  void moveToScene(String sceneId) {
    if (sceneId == _current.sceneId) return;
    _changeQuietly(_current.copyWith(sceneId: sceneId), (store) => store.saveScene(sceneId));
  }

  void markHintSeen() =>
      _changeQuietly(_current.copyWith(isHintSeen: true), (store) => store.saveHintSeen());

  void _changeQuietly(DeskSettings next, Future<void> Function(DeskSettingsStore store) save) {
    state = AsyncData(next);
    final store = ref.read(deskSettingsStoreProvider);
    unawaited(saveQuietly('the desk page', () => save(store)));
  }
}
