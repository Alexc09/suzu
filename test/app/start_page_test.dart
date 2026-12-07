import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/shell/main_tab.dart';
import 'package:music_player/app/wiring/app_navigation.dart';
import 'package:music_player/app/wiring/start_page.dart';
import 'package:music_player/data/settings/per_phone_settings.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/settings/playback/playback_settings.dart';

void main() {
  test('Open the app on picks the start tab', () {
    expect(startTabFor(StartPage.home, 'search'), MainTab.home);
    expect(startTabFor(StartPage.library, 'search'), MainTab.library);
    expect(startTabFor(StartPage.last, 'playlists'), MainTab.playlists);
    // Nothing saved yet, or a name from a damaged file: Home.
    expect(startTabFor(StartPage.last, null), MainTab.home);
    expect(startTabFor(StartPage.last, 'queue'), MainTab.home);
  });

  test('the start tab is read from the saved settings', () async {
    final store = InMemorySettingsStore({
      PlaybackSettings.startPageKey: 'last',
      lastTabKey: 'playlists',
    });
    expect(await loadStartTab(store), MainTab.playlists);
    // Saved by a version that had a Search tab.
    await store.write({PlaybackSettings.startPageKey: 'last', lastTabKey: 'search'});
    expect(await loadStartTab(store), MainTab.home);
    expect(await loadStartTab(InMemorySettingsStore()), MainTab.home);
  });

  test('the app opens on the start tab and saves each tab it goes to', () async {
    final store = InMemorySettingsStore();
    final container = ProviderContainer(
      overrides: [
        sharedSettingsStoreProvider.overrideWithValue(store),
        initialTabProvider.overrideWithValue(MainTab.library),
      ],
    );
    addTearDown(container.dispose);
    expect(container.read(currentTabProvider), MainTab.library);

    container.read(lastTabRecorderProvider);
    container.read(currentTabProvider.notifier).select(MainTab.playlists);
    await pumpEventQueue();

    expect((await store.read())[lastTabKey], 'playlists');
  });
}
