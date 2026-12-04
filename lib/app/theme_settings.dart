import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_color_theme.dart';
import '../core/theme/app_palette.dart';

/// The look the user picked: light, dark or follow the system; the colour theme; and the hue
/// the Tonal theme uses (the playing song's cover hue, or the default blue).
@immutable
class ThemeSettings {
  const ThemeSettings({
    this.themeMode = ThemeMode.system,
    this.colorTheme = AppColorTheme.tonal,
    this.tonalHue = tonalDefaultHue,
  });

  final ThemeMode themeMode;
  final AppColorTheme colorTheme;
  final double tonalHue;

  ThemeSettings copyWith({ThemeMode? themeMode, AppColorTheme? colorTheme, double? tonalHue}) =>
      ThemeSettings(
        themeMode: themeMode ?? this.themeMode,
        colorTheme: colorTheme ?? this.colorTheme,
        tonalHue: tonalHue ?? this.tonalHue,
      );

  @override
  bool operator ==(Object other) =>
      other is ThemeSettings &&
      other.themeMode == themeMode &&
      other.colorTheme == colorTheme &&
      other.tonalHue == tonalHue;

  @override
  int get hashCode => Object.hash(themeMode, colorTheme, tonalHue);
}

/// Holds [ThemeSettings]. Not saved yet: the settings store arrives with the data layer, and
/// Settings › Look will call these setters.
class ThemeSettingsNotifier extends Notifier<ThemeSettings> {
  @override
  ThemeSettings build() => const ThemeSettings();

  void setThemeMode(ThemeMode mode) => state = state.copyWith(themeMode: mode);

  void setColorTheme(AppColorTheme colorTheme) => state = state.copyWith(colorTheme: colorTheme);

  /// The playing song's cover hue (spec §1.1); only the Tonal theme uses it.
  void setTonalHue(double hue) => state = state.copyWith(tonalHue: hue);
}

final themeSettingsProvider = NotifierProvider<ThemeSettingsNotifier, ThemeSettings>(
  ThemeSettingsNotifier.new,
);
