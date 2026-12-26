import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/logic/hidden_mixes.dart';
import 'package:music_player/data/logic/sound_mixes.dart';
import 'package:music_player/data/settings/hidden_mixes_store.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';

import 'settings/full_settings_store.dart';

SoundMix _mix(int index, List<double> centre) => SoundMix(
  mixIndex: index,
  songIds: [index],
  centre: Float32List.fromList(centre),
  energyMean: 0,
  mood: MixMood.calm,
  exampleSongIds: [index],
);

void main() {
  final calm = _mix(0, [0.9, 0.1, -0.4]);
  final loud = _mix(1, [-0.2, 0.95, 0.2]);

  test('a hidden mix is found again when the songs were grouped anew', () {
    final code = hiddenMixCode(calm);
    expect(matchHiddenMixes([calm, loud], [code]), {0: code});
    final regrouped = [
      _mix(0, [-0.25, 0.9, 0.25]),
      _mix(5, [0.88, 0.14, -0.42]),
    ];
    expect(matchHiddenMixes(regrouped, [code]), {5: code});
  });

  test('two codes never mean the same mix; unreadable and other-sized ones are left out', () {
    final codes = [hiddenMixCode(loud), hiddenMixCode(calm)];
    expect(matchHiddenMixes([calm, loud], codes).keys, [1, 0]);
    expect(matchHiddenMixes([calm], [codes[1], codes[0]]).keys, [0]);
    expect(
      matchHiddenMixes(
        [calm, loud],
        [
          'not base64!',
          hiddenMixCode(_mix(2, [1])),
        ],
      ),
      isEmpty,
    );
  });

  test('hidden mixes survive a restart, and Show on Home again takes one out', () async {
    final store = InMemorySettingsStore();
    ProviderContainer start() {
      final container = ProviderContainer(
        overrides: [sharedSettingsStoreProvider.overrideWithValue(store)],
      );
      addTearDown(container.dispose);
      return container;
    }

    final calmCode = await start().read(hiddenMixesProvider.notifier).hide(calm);
    final reopened = start();
    final loudCode = await reopened.read(hiddenMixesProvider.notifier).hide(loud);
    expect(await start().read(hiddenMixesProvider.future), [calmCode, loudCode]);
    await reopened.read(hiddenMixesProvider.notifier).showAgain(calmCode);
    expect(await start().read(hiddenMixesProvider.future), [loudCode]);
  });

  test('a mix that could not be hidden on a full phone is not hidden', () async {
    final store = FullSettingsStore();
    final container = ProviderContainer(
      overrides: [sharedSettingsStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    final hidden = container.read(hiddenMixesProvider.notifier);
    final calmCode = await hidden.hide(calm);
    store.isFull = true;
    await expectLater(hidden.hide(loud), throwsException);
    expect(await container.read(hiddenMixesProvider.future), [calmCode]);
    store.isFull = false;
    await container.read(keyValueSettingsProvider).write('other', 1);
    expect(store.saved[HiddenMixesNotifier.settingsKey], [calmCode]);
  });
}
