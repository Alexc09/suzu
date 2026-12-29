import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/settings/playback/playback_settings.dart';
import 'package:music_player/features/settings/playback/playback_settings_view_model.dart';
import 'package:music_player/platform/fake_playback_settings_service.dart';
import 'package:music_player/platform/playback_settings_service.dart';

void main() {
  group('PlaybackSettings', () {
    test('defaults are the design defaults', () {
      const settings = PlaybackSettings();
      expect(settings.isGapless, isTrue);
      expect(settings.songFade, SongFade.off);
      expect(settings.isFadeOnPauseOn, isFalse);
      expect(settings.startPage, StartPage.home);
      expect(settings.isResumeAfterCallOn, isTrue);
      expect(settings.isPlayOnHeadphonesOn, isFalse);
      expect(settings.isSkipSilenceOn, isFalse);
      expect(settings.isKeepQueueOn, isFalse);
    });

    test('saves and reads back every choice', () {
      const settings = PlaybackSettings(
        isGapless: false,
        songFade: SongFade.long,
        isFadeOnPauseOn: false,
        startPage: StartPage.last,
        isResumeAfterCallOn: false,
        isPlayOnHeadphonesOn: true,
        isSkipSilenceOn: true,
        isKeepQueueOn: true,
      );
      expect(PlaybackSettings.fromJson(settings.toJson()), settings);
    });

    test('a damaged or missing value keeps its default', () {
      final settings = PlaybackSettings.fromJson({
        PlaybackSettings.gaplessKey: 'yes',
        PlaybackSettings.songFadeKey: 'medium',
        PlaybackSettings.startPageKey: 3,
      });
      expect(settings, const PlaybackSettings());
    });

    test('fade lengths are 2 and 6 seconds', () {
      expect(SongFade.off.length, Duration.zero);
      expect(SongFade.short.length, const Duration(seconds: 2));
      expect(SongFade.long.length, const Duration(seconds: 6));
    });
  });

  group('PlaybackSettingsViewModel', () {
    late FakePlaybackSettingsService player;
    late InMemorySettingsStore store;
    late ProviderContainer container;

    setUp(() {
      player = FakePlaybackSettingsService();
      store = InMemorySettingsStore();
      container = ProviderContainer(
        overrides: [
          sharedSettingsStoreProvider.overrideWithValue(store),
          playbackSettingsServiceProvider.overrideWithValue(player),
        ],
      );
      addTearDown(container.dispose);
    });

    test('sends the saved choices to the player when read', () async {
      await store.write({PlaybackSettings.songFadeKey: 'short'});
      await container.read(playbackSettingsProvider.future);
      await pumpEventQueue();
      expect(player.last, {
        'isGapless': true,
        'songFade': const Duration(seconds: 2),
        'pauseFade': Duration.zero,
        'isResumeAfterCallOn': true,
        'isPlayOnHeadphonesOn': false,
        'isSkipSilenceOn': false,
        'isKeepQueueOn': false,
      });
    });

    test('a change is saved and sent at once', () async {
      await container.read(playbackSettingsProvider.future);
      final viewModel = container.read(playbackSettingsProvider.notifier);

      await viewModel.setFadeOnPause(true);
      await viewModel.setSkipSilence(true);
      await viewModel.setSongFade(SongFade.long);

      expect(player.last!['pauseFade'], const Duration(milliseconds: 300));
      expect(player.last!['isSkipSilenceOn'], isTrue);
      expect(player.last!['songFade'], const Duration(seconds: 6));
      final saved = await store.read();
      expect(saved[PlaybackSettings.fadeOnPauseKey], isTrue);
      expect(saved[PlaybackSettings.skipSilenceKey], isTrue);
      expect(saved[PlaybackSettings.songFadeKey], 'long');
    });

    test('the start page is saved but needs nothing from the player', () async {
      await container.read(playbackSettingsProvider.future);
      await pumpEventQueue();
      final sends = player.applied.length;
      await container.read(playbackSettingsProvider.notifier).setStartPage(StartPage.library);
      expect((await store.read())[PlaybackSettings.startPageKey], 'library');
      // Sent again (all choices go together), with the same player values.
      expect(player.applied.length, sends + 1);
      expect(player.applied.last, player.applied[sends - 1]);
    });
  });
}
