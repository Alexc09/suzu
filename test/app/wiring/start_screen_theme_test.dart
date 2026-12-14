import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/theme_settings.dart';
import 'package:music_player/app/wiring/start_screen_theme.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/features/settings/app_settings.dart';
import 'package:music_player/features/settings/app_settings_view_model.dart';
import 'package:music_player/platform/fake_system_service.dart';
import 'package:music_player/platform/providers.dart';

void main() {
  test('Android gets the saved theme at the start and each new one, not cover colours', () async {
    final system = FakeSystemService();
    final container = ProviderContainer(
      overrides: [
        systemServiceProvider.overrideWithValue(system),
        initialAppSettingsProvider.overrideWithValue(
          const AppSettings(theme: AppThemeChoice.dark),
        ),
      ],
    );
    addTearDown(container.dispose);

    container.read(startScreenThemeSyncProvider);
    expect(system.startScreenThemes, [AppThemeChoice.dark]);

    container.read(themeSettingsProvider.notifier).setCoverHue(120);
    await pumpEventQueue();
    expect(system.startScreenThemes, [AppThemeChoice.dark]);

    await container.read(appSettingsProvider.notifier).setTheme(AppThemeChoice.fox);
    expect(system.startScreenThemes, [AppThemeChoice.dark, AppThemeChoice.fox]);
  });
}
