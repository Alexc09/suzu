import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme_choice.dart';
import '../../features/settings/app_settings_view_model.dart';
import '../../platform/providers.dart';

/// Tells Android the theme picked in Settings › Look › Theme, so the screen it shows while the app
/// starts has the colour of the app's first page: now, and whenever the theme changes. Read once
/// by the main shell.
final startScreenThemeSyncProvider = Provider<void>((ref) {
  final system = ref.watch(systemServiceProvider);
  Future<void> send(AppThemeChoice theme) async {
    try {
      await system.setStartScreenTheme(theme);
    } on PlatformException catch (error) {
      // The start screen then keeps its last colour until the next change or start.
      debugPrint('Start screen theme not sent: $error');
    }
  }

  ref.listen(
    appSettingsProvider.select((settings) => settings.theme),
    (_, theme) => unawaited(send(theme)),
    fireImmediately: true,
  );
});
