import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/shell/main_tab.dart';
import 'package:music_player/app/wiring/app_navigation.dart';
import 'package:music_player/app/wiring/start_page.dart';
import 'package:music_player/data/logic/song_sort.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/features/library/songs_tab_view_model.dart';
import 'package:music_player/features/sound/sound_view_model.dart';
import 'package:music_player/features/styles/styles_sort.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/providers.dart';

import '../data/settings/full_settings_store.dart';

/// How a page looks changes also on a full phone, without an error that nobody catches (the test
/// fails on one).
void main() {
  late ProviderContainer container;

  setUp(() {
    final sound = FakeSoundService();
    addTearDown(sound.dispose);
    container = ProviderContainer(
      overrides: [
        sharedSettingsStoreProvider.overrideWithValue(FullSettingsStore()..isFull = true),
        soundServiceProvider.overrideWithValue(sound),
      ],
    );
    addTearDown(container.dispose);
  });

  test('another tab', () async {
    container.read(lastTabRecorderProvider);
    container.read(currentTabProvider.notifier).select(MainTab.playlists);
    await pumpEventQueue();
    expect(container.read(currentTabProvider), MainTab.playlists);
  });

  test('the Advanced equalizer', () async {
    container.listen(soundViewModelProvider, (_, _) {});
    await pumpEventQueue();
    container.read(soundViewModelProvider.notifier).setView(SoundView.advanced);
    await pumpEventQueue();
    expect(container.read(soundViewModelProvider).view, SoundView.advanced);
  });

  test('the order of the songs', () async {
    const order = SongSortChoice(SongSortKey.artist, SortDirection.descending);
    container.read(songSortProvider.notifier).pick(order);
    await pumpEventQueue();
    expect(container.read(songSortProvider), order);
  });

  test('the order of the styles', () async {
    await container.read(stylesSortProvider.notifier).pick(StylesSort.aToZ);
    expect(container.read(stylesSortProvider), StylesSort.aToZ);
  });
}
