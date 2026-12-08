import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme_choice.dart';
import '../features/settings/app_settings_view_model.dart';

/// The theme the user picked and the hue it takes from the playing song's cover.
@immutable
class ThemeSettings {
  const ThemeSettings({this.theme = AppThemeChoice.system, this.coverHue});

  final AppThemeChoice theme;

  /// Null uses the theme's own colours: "Colours follow the song" is off, nothing has played, or
  /// the cover has no colour.
  final double? coverHue;

  @override
  bool operator ==(Object other) =>
      other is ThemeSettings && other.theme == theme && other.coverHue == coverHue;

  @override
  int get hashCode => Object.hash(theme, coverHue);
}

/// The look from the saved app settings (Settings › Look), plus the playing song's cover hue. Change
/// the theme and the switch through `appSettingsProvider`, so they are saved.
class ThemeSettingsNotifier extends Notifier<ThemeSettings> {
  /// Kept while the switch is off, so turning it on shows the song's colours at once.
  double? _latestCoverHue;

  @override
  ThemeSettings build() {
    final (theme, doColoursFollowSong) = ref.watch(
      appSettingsProvider.select((settings) => (settings.theme, settings.doColoursFollowSong)),
    );
    return ThemeSettings(theme: theme, coverHue: doColoursFollowSong ? _latestCoverHue : null);
  }

  /// The playing song's cover hue, or null when the cover has no colour.
  void setCoverHue(double? hue) {
    _latestCoverHue = hue;
    if (ref.read(appSettingsProvider).doColoursFollowSong) {
      state = ThemeSettings(theme: state.theme, coverHue: hue);
    }
  }
}

final themeSettingsProvider =
    NotifierProvider<ThemeSettingsNotifier, ThemeSettings>(
      ThemeSettingsNotifier.new,
    );
