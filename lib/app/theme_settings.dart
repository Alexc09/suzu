import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_color_theme.dart';
import '../core/theme/app_palette.dart';
import '../core/theme/app_theme_choice.dart';
import '../features/settings/app_settings.dart';
import '../features/settings/app_settings_view_model.dart';

/// The wallpaper's main hue (Android 12+ dynamic colour, "Material You"), or null when the phone
/// does not offer one. Null until the platform bridge reads it (no bridge call exists yet), so
/// Material You shows the default blue for now.
final wallpaperHueProvider = Provider<double?>((ref) => null);

/// The look the user picked: light, dark, AMOLED black or follow the system; the colour theme;
/// and the hue the Tonal theme uses (the playing song's cover hue, or the default blue).
@immutable
class ThemeSettings {
  const ThemeSettings({
    this.theme = AppThemeChoice.system,
    this.colorTheme = AppColorTheme.tonal,
    this.tonalHue = tonalDefaultHue,
  });

  final AppThemeChoice theme;
  final AppColorTheme colorTheme;
  final double tonalHue;

  ThemeSettings copyWith({
    AppThemeChoice? theme,
    AppColorTheme? colorTheme,
    double? tonalHue,
  }) => ThemeSettings(
    theme: theme ?? this.theme,
    colorTheme: colorTheme ?? this.colorTheme,
    tonalHue: tonalHue ?? this.tonalHue,
  );

  @override
  bool operator ==(Object other) =>
      other is ThemeSettings &&
      other.theme == theme &&
      other.colorTheme == colorTheme &&
      other.tonalHue == tonalHue;

  @override
  int get hashCode => Object.hash(theme, colorTheme, tonalHue);
}

/// The look from the saved app settings (Settings › Look), plus the Tonal hue: the playing
/// song's cover hue or the wallpaper's, as Settings › Look › Colour source says. Change the theme
/// mode, colour theme and colour source through `appSettingsProvider`, so they are saved.
class ThemeSettingsNotifier extends Notifier<ThemeSettings> {
  double _coverHue = tonalDefaultHue;

  @override
  ThemeSettings build() {
    final look = ref.watch(
      appSettingsProvider.select(
        (settings) =>
            (settings.theme, settings.colorTheme, settings.colourSource),
      ),
    );
    return ThemeSettings(
      theme: look.$1,
      colorTheme: look.$2,
      tonalHue: switch (look.$3) {
        ColourSource.albumArt => _coverHue,
        ColourSource.materialYou =>
          ref.watch(wallpaperHueProvider) ?? tonalDefaultHue,
      },
    );
  }

  /// The playing song's cover hue (spec §1.1); only the Tonal theme uses it, and only while the
  /// colour source is Album art.
  void setTonalHue(double hue) {
    _coverHue = hue;
    if (ref.read(appSettingsProvider).colourSource == ColourSource.albumArt) {
      state = state.copyWith(tonalHue: hue);
    }
  }
}

final themeSettingsProvider =
    NotifierProvider<ThemeSettingsNotifier, ThemeSettings>(
      ThemeSettingsNotifier.new,
    );
