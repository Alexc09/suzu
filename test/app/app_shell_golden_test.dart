import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/app.dart';
import 'package:music_player/app/theme_settings.dart';
import 'package:music_player/core/widgets/mini_player.dart';

import '../core/ui_test_kit.dart';
import '../core/widgets/sample_widgets.dart';

/// Screenshots of the shell (Home placeholder, mini player, bottom navigation) at 412 × 915,
/// to compare with the prototype's Home tab. Files live in test/core/goldens/.
void main() {
  setUpAll(loadAppFonts);

  for (final (name, mode, textScale) in [
    ('light', ThemeMode.light, 1.0),
    ('dark', ThemeMode.dark, 1.0),
    ('light_200_text', ThemeMode.light, largeTextScale),
  ]) {
    testWidgets('shell · $name', (tester) async {
      usePhoneWindow(tester);
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(themeSettingsProvider.notifier).setThemeMode(mode);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MusicPlayerApp(
            miniPlayer: MiniPlayer(
              state: miniPlayerSample,
              onOpen: () {},
              onPlayPause: () {},
              onSkipNext: () {},
              onSkipPrevious: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MusicPlayerApp),
        matchesGoldenFile('../core/goldens/shell_$name.png'),
      );
    });
  }
}
