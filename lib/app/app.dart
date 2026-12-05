import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n/app_localizations.dart';
import '../core/settings/ai_enabled.dart';
import '../core/theme/app_motion.dart';
import '../core/theme/app_theme.dart';
import 'app_gate.dart';
import 'theme_settings.dart';
import 'wiring/app_navigation.dart';
import 'wiring/shuffle_wiring.dart';

/// The app root: themes from [themeSettingsProvider], English wording, and onboarding or the
/// main shell ([AppGate]).
class MusicPlayerApp extends ConsumerWidget {
  const MusicPlayerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(themeSettingsProvider);
    ref.listen<bool>(aiEnabledProvider, (wasOn, isOn) {
      if (wasOn == true && !isOn) ref.read(shuffleFlowProvider).onAiTurnedOff();
    });
    return MaterialApp(
      navigatorKey: ref.watch(rootNavigatorKeyProvider),
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(
        settings.colorTheme,
        Brightness.light,
        tonalHue: settings.tonalHue,
      ),
      darkTheme: buildAppTheme(
        settings.colorTheme,
        Brightness.dark,
        tonalHue: settings.tonalHue,
      ),
      themeMode: settings.themeMode,
      // A new cover hue blends over 420 ms like the prototype (spec §1.1).
      themeAnimationDuration: AppMotion.hueChange,
      themeAnimationCurve: AppMotion.hueChangeCurve,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const AppGate(),
    );
  }
}
