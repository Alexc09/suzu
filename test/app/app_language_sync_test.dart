import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/app_language_sync.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/settings/app_settings.dart';
import 'package:music_player/features/settings/app_settings_view_model.dart';
import 'package:music_player/platform/fake_app_language_service.dart';
import 'package:music_player/platform/pigeon_app_language_service.dart';
import 'package:music_player/platform/providers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Android hears the language at the start and at each change', () async {
    final service = FakeAppLanguageService();
    final container = ProviderContainer(
      overrides: [
        sharedSettingsStoreProvider.overrideWithValue(InMemorySettingsStore()),
        initialAppSettingsProvider.overrideWithValue(const AppSettings(appLanguage: 'id')),
        appLanguageServiceProvider.overrideWithValue(service),
      ],
    );
    addTearDown(container.dispose);
    container.listen(appLanguageSyncProvider, (_, _) {});
    expect(service.sent, ['id']);

    await container.read(appSettingsProvider.notifier).setAppLanguage('de');
    await container.pump();
    await container.read(appSettingsProvider.notifier).setAppLanguage(null);
    await container.pump();
    expect(service.sent, ['id', 'de', null]);
  });

  test(
    'where nothing answers (iOS) nothing happens',
    () => PigeonAppLanguageService().setAppLanguage('de'),
  );
}
