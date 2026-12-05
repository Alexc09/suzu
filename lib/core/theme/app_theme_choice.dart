import 'package:flutter/material.dart';

/// The four choices in Settings › Look › Theme (design change 26, 2026-12-05).
///
/// [amoledBlack] is the dark theme with pure black surfaces, so every colour theme's dark
/// colours still apply.
enum AppThemeChoice {
  light,
  dark,
  amoledBlack,
  system;

  ThemeMode get themeMode => switch (this) {
    light => ThemeMode.light,
    dark || amoledBlack => ThemeMode.dark,
    system => ThemeMode.system,
  };

  bool get isAmoledBlack => this == amoledBlack;
}
