import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n/app_localizations.dart';
import '../core/theme/app_motion.dart';
import '../core/theme/app_theme.dart';
import 'shell/app_shell.dart';
import 'theme_settings.dart';

/// The app root: themes from [themeSettingsProvider], English wording, and the main shell.
class MusicPlayerApp extends ConsumerWidget {
  const MusicPlayerApp({super.key, this.miniPlayer});

  /// The mini player for the shell; null until the player feature provides one.
  final Widget? miniPlayer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(themeSettingsProvider);
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(settings.colorTheme, Brightness.light, tonalHue: settings.tonalHue),
      darkTheme: buildAppTheme(settings.colorTheme, Brightness.dark, tonalHue: settings.tonalHue),
      themeMode: settings.themeMode,
      // A new cover hue blends over 420 ms like the prototype (spec §1.1).
      themeAnimationDuration: AppMotion.hueChange,
      themeAnimationCurve: AppMotion.hueChangeCurve,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: AppShell(miniPlayer: miniPlayer),
    );
  }
}
