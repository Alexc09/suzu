import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/settings/desk_settings_store.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/desk/desk_settings.dart';
import 'package:music_player/features/settings/backup/per_phone_settings.dart';

import '../../data/settings/full_settings_store.dart';

void main() {
  ProviderContainer appOn(SettingsStore store) {
    final container = ProviderContainer(
      overrides: [sharedSettingsStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('the scene, the switch and the hint are kept for the next start of the app', () async {
    final store = InMemorySettingsStore();
    final app = appOn(store);
    expect(await app.read(deskSettingsProvider.future), const DeskSettings());
    final settings = app.read(deskSettingsProvider.notifier)..markHintSeen();
    await settings.chooseScene('calm');
    await settings.setDimsAtNight(false);
    await pumpEventQueue();
    expect(await store.read(), {
      'desk.scene': 'calm',
      'desk.dimAtNight': false,
      'desk.hintSeen': true,
    });
    expect(
      await appOn(store).read(deskSettingsProvider.future),
      const DeskSettings(sceneId: 'calm', dimsAtNight: false, isHintSeen: true),
    );
  });

  test('damaged values read as the standard ones', () async {
    final store = InMemorySettingsStore({
      'desk.scene': 7,
      'desk.dimAtNight': 'no',
      'desk.hintSeen': 1,
    });
    expect(await appOn(store).read(deskSettingsProvider.future), const DeskSettings());
  });

  test('a full phone keeps the scene swiped to, and changes nothing that was picked', () async {
    final app = appOn(FullSettingsStore()..isFull = true);
    await app.read(deskSettingsProvider.future);
    final settings = app.read(deskSettingsProvider.notifier)..moveToScene('calm');
    await pumpEventQueue();
    expect(app.read(deskSettingsProvider).value?.sceneId, 'calm');
    await expectLater(settings.chooseScene('record'), throwsA(isA<FileSystemException>()));
    await expectLater(settings.setDimsAtNight(false), throwsA(isA<FileSystemException>()));
    expect(app.read(deskSettingsProvider).value, const DeskSettings(sceneId: 'calm'));
  });

  test('a restore replaces what the open app shows', () async {
    final app = appOn(InMemorySettingsStore());
    await app.read(deskSettingsProvider.future);
    await app.read(keyValueSettingsProvider).replaceAll({'desk.scene': 'calm'});
    app.invalidate(keyValueSettingsProvider);
    expect((await app.read(deskSettingsProvider.future)).sceneId, 'calm');
  });

  test('a backup holds all three', () {
    for (final key in [
      DeskSettingsStore.sceneKey,
      DeskSettingsStore.dimAtNightKey,
      DeskSettingsStore.hintSeenKey,
    ]) {
      expect(isPerPhoneSetting(key), isFalse, reason: key);
    }
  });
}
