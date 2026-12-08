import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'app_theme_choice.dart';

/// The app's dark theme in the colours picked by the user, also while the app is light: for words
/// and buttons that lie on a darkened picture.
ThemeData darkThemeOf(BuildContext context) {
  final theme = Theme.of(context);
  if (theme.brightness == Brightness.dark) return theme;
  return context.findAncestorWidgetOfExactType<MaterialApp>()?.darkTheme ??
      buildAppTheme(AppThemeChoice.system, Brightness.dark);
}
