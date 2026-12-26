import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/save_quietly.dart';
import '../../data/settings/per_phone_settings.dart';
import '../../data/settings/settings_providers.dart';
import '../../data/settings/settings_store.dart';
import '../../features/settings/playback/playback_settings.dart';
import '../shell/main_tab.dart';
import 'app_navigation.dart';

/// Settings › Playback › "Open the app on": the main tab shown at start. "Last page" is the tab
/// the user was on last, which [lastTabRecorderProvider] saves under [lastTabKey].
///
/// Reads the start tab before the first frame (with the other start-up values).
Future<MainTab> loadStartTab(SettingsStore store) async {
  final saved = await store.read();
  return startTabFor(PlaybackSettings.fromJson(saved).startPage, saved[lastTabKey]);
}

MainTab startTabFor(StartPage page, Object? lastTabName) => switch (page) {
  StartPage.home => MainTab.home,
  StartPage.library => MainTab.library,
  StartPage.last =>
    MainTab.values.where((tab) => tab.name == lastTabName).firstOrNull ?? MainTab.home,
};

/// Saves the main tab each time it changes, for "Last page". Read once by the main shell.
final lastTabRecorderProvider = Provider<void>((ref) {
  ref.listen(currentTabProvider, (previous, next) {
    if (previous == next) return;
    final settings = ref.read(keyValueSettingsProvider);
    unawaited(saveQuietly('the last tab', () => settings.write(lastTabKey, next.name)));
  });
});
