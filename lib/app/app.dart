import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/delete/undo_countdown.dart';
import '../core/glass/glass.dart';
import '../core/l10n/app_localizations.dart';
import '../core/settings/ai_enabled.dart';
import '../core/theme/app_motion.dart';
import '../core/theme/app_status_bar.dart';
import '../core/theme/app_theme.dart';
import '../features/settings/app_languages.dart';
import '../features/settings/app_settings_view_model.dart';
import '../platform/providers.dart';
import '../core/widgets/double_tap_guard.dart';
import '../core/widgets/over_sheets.dart';
import 'app_gate.dart';
import 'theme_settings.dart';
import 'wiring/app_language_sync.dart';
import 'wiring/app_navigation.dart';
import 'wiring/now_playing_front.dart';
import 'wiring/shuffle_wiring.dart';
import 'wiring/undo_stay_wiring.dart';

/// Kept while the app rebuilds, as a navigator's observers are compared one by one.
final rootDoubleTapObserverProvider = Provider<DoubleTapRouteObserver>(
  (ref) => DoubleTapRouteObserver(),
);

/// The app root: themes from [themeSettingsProvider], the app language, and onboarding or the
/// main shell ([AppGate]).
class MusicPlayerApp extends ConsumerWidget {
  const MusicPlayerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(themeSettingsProvider);
    final appLanguage = ref.watch(appSettingsProvider.select((settings) => settings.appLanguage));
    final isHighContrastText = ref.watch(highContrastTextProvider).value ?? false;
    ref.listen<bool>(aiEnabledProvider, (wasOn, isOn) {
      if (wasOn == true && !isOn) ref.read(shuffleFlowProvider).onAiTurnedOff();
    });
    ref.watch(appLanguageSyncProvider);
    return MaterialApp(
      navigatorKey: ref.watch(rootNavigatorKeyProvider),
      navigatorObservers: [
        ref.watch(nowPlayingObserverProvider),
        ref.watch(rootDoubleTapObserverProvider),
      ],
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(settings.theme, Brightness.light, coverHue: settings.coverHue),
      darkTheme: buildAppTheme(settings.theme, Brightness.dark, coverHue: settings.coverHue),
      themeMode: settings.theme.themeMode,
      // A new cover hue blends over 420 ms like the prototype (spec §1.1).
      themeAnimationDuration: AppMotion.hueChange,
      themeAnimationCurve: AppMotion.hueChangeCurve,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      // Null follows the phone's language (Settings › Look › App language).
      locale: pickedAppLanguage(appLanguage),
      builder: (context, child) => AppStatusBarStyle(
        child: DoubleTapGuard(
          child: UndoStay(
            duration: ref.watch(undoStayProvider),
            child: GlassHost(
              isTransparencyReduced: isHighContrastText,
              child: OverSheets(child: child!),
            ),
          ),
        ),
      ),
      home: const AppGate(),
    );
  }
}
