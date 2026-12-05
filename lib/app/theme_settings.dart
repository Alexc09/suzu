import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_color_theme.dart';
import '../core/theme/app_palette.dart';
import '../core/theme/app_theme_choice.dart';
import '../features/settings/app_settings_view_model.dart';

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

/// The look from the saved app settings (Settings › Look), plus the Tonal hue. Change the
/// theme mode and colour theme through `appSettingsProvider`, so they are saved.
class ThemeSettingsNotifier extends Notifier<ThemeSettings> {
  double _tonalHue = tonalDefaultHue;

  @override
  ThemeSettings build() {
    final look = ref.watch(
      appSettingsProvider.select(
        (settings) => (settings.theme, settings.colorTheme),
      ),
    );
    return ThemeSettings(
      theme: look.$1,
      colorTheme: look.$2,
      tonalHue: _tonalHue,
    );
  }

  /// The playing song's cover hue (spec §1.1); only the Tonal theme uses it.
  void setTonalHue(double hue) {
    _tonalHue = hue;
    state = state.copyWith(tonalHue: hue);
  }
}

final themeSettingsProvider =
    NotifierProvider<ThemeSettingsNotifier, ThemeSettings>(
      ThemeSettingsNotifier.new,
    );
