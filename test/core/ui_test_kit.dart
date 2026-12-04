import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_color_theme.dart';
import 'package:music_player/core/theme/app_theme.dart';

/// Shared kit for widget tests: real bundled fonts, the app theme, English wording, and the
/// 412 dp phone width the design uses.

/// The design's phone frame in dp (spec §1.4).
const Size phoneSize = Size(412, 915);

/// Text scale for the large-text checks (spec §1.3: design for 200%).
const double largeTextScale = 2.0;

bool _fontsLoaded = false;

/// Loads every font in the app's FontManifest (Figtree, Roboto Flex, Material Symbols, Material
/// Icons), so goldens show the real glyphs instead of test boxes.
Future<void> loadAppFonts() async {
  if (_fontsLoaded) return;
  final manifest = jsonDecode(await rootBundle.loadString('FontManifest.json')) as List<dynamic>;
  for (final entry in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(entry['family'] as String);
    for (final font in (entry['fonts'] as List<dynamic>).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
  _fontsLoaded = true;
}

/// Sets the test window to a phone of [size] dp at [pixelRatio], reset after the test.
void usePhoneWindow(WidgetTester tester, {Size size = phoneSize, double pixelRatio = 2}) {
  tester.view.physicalSize = size * pixelRatio;
  tester.view.devicePixelRatio = pixelRatio;
  addTearDown(tester.view.reset);
}

/// Wraps [child] in a themed, localized app at [brightness] and [textScale].
Widget themedApp(
  Widget child, {
  Brightness brightness = Brightness.light,
  AppColorTheme colorTheme = AppColorTheme.tonal,
  double textScale = 1,
  bool disableAnimations = false,
}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: buildAppTheme(colorTheme, brightness),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  builder: (context, app) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(textScaler: TextScaler.linear(textScale), disableAnimations: disableAnimations),
    child: app!,
  ),
  home: Scaffold(body: child),
);

/// The combinations every shared widget is checked in: light, dark, and light at 200% text.
const themeVariants = <({String name, Brightness brightness, double textScale})>[
  (name: 'light', brightness: Brightness.light, textScale: 1),
  (name: 'dark', brightness: Brightness.dark, textScale: 1),
  (name: 'light 200% text', brightness: Brightness.light, textScale: largeTextScale),
];

/// Checks Android's 48 dp touch-target and label guidelines on what is on screen.
Future<void> expectAccessibleTapTargets(WidgetTester tester) async {
  final handle = tester.ensureSemantics();
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  handle.dispose();
}
