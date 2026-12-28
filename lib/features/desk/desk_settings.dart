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

  void chooseScene(String sceneId) {
    if (sceneId == _current.sceneId) return;
    _change(_current.copyWith(sceneId: sceneId), (store) => store.saveScene(sceneId));
  }

  void setDimsAtNight(bool dimsAtNight) => _change(
    _current.copyWith(dimsAtNight: dimsAtNight),
    (store) => store.saveDimsAtNight(dimsAtNight),
  );

  void markHintSeen() =>
      _change(_current.copyWith(isHintSeen: true), (store) => store.saveHintSeen());

  void _change(DeskSettings next, Future<void> Function(DeskSettingsStore store) save) {
    state = AsyncData(next);
    final store = ref.read(deskSettingsStoreProvider);
    unawaited(saveQuietly('the desk page', () => save(store)));
  }
}
