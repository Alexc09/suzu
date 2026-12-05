import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/lyrics/lyrics_settings.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';

void main() {
  ProviderContainer containerWith(InMemorySettingsStore store) {
    final container = ProviderContainer(
      overrides: [sharedSettingsStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('defaults: online lookups off, translation on, karaoke word by word on', () async {
    final container = containerWith(InMemorySettingsStore());
    container.read(lyricsSettingsProvider);
    await pumpEventQueue();
    expect(container.read(lyricsSettingsProvider), const LyricsSettings(
      isOnlineLookupOn: false,
      showsTranslation: true,
      isKaraokeWordByWord: true,
    ));
  });

  test('changes are saved and read back after a restart; wrong types read as defaults', () async {
    final store = InMemorySettingsStore({'lyrics.showTranslation': 'yes'});
    final container = containerWith(store);
    await container.read(lyricsSettingsProvider.notifier).setOnlineLookup(true);
    await container.read(lyricsSettingsProvider.notifier).setKaraokeWordByWord(false);
    expect(store.saved['lyrics.onlineLookup'], true);

    final restarted = containerWith(store);
    restarted.read(lyricsSettingsProvider);
    await pumpEventQueue();
    expect(restarted.read(lyricsSettingsProvider), const LyricsSettings(
      isOnlineLookupOn: true,
      showsTranslation: true,
      isKaraokeWordByWord: false,
    ));
  });

  test('a change made right at start keeps the other saved switches', () async {
    final store = InMemorySettingsStore({'lyrics.karaokeWordByWord': false});
    final container = containerWith(store);
    await container.read(lyricsSettingsProvider.notifier).setOnlineLookup(true);
    expect(store.saved['lyrics.karaokeWordByWord'], false);
    expect(container.read(lyricsSettingsProvider).isKaraokeWordByWord, isFalse);
  });
}
