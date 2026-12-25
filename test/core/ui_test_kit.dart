import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/delete/undo_countdown.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_motion.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/double_tap_guard.dart';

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

/// Wraps [child] in a themed, localized app at [brightness] and [textScale], where every Undo stays
/// [undoStay]. [locale] is the app's language (English when null).
Widget themedApp(
  Widget child, {
  Brightness brightness = Brightness.light,
  AppThemeChoice theme = AppThemeChoice.system,
  double textScale = 1,
  bool disableAnimations = false,
  TextDirection? textDirection,
  GlobalKey<NavigatorState>? navigatorKey,
  Duration undoStay = AppMotion.deleteUndoCard,
  Locale? locale,
}) => MaterialApp(
  locale: locale,
  debugShowCheckedModeBanner: false,
  navigatorKey: navigatorKey,
  navigatorObservers: [DoubleTapRouteObserver()],
  theme: buildAppTheme(theme, brightness),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  builder: (context, app) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(textScaler: TextScaler.linear(textScale), disableAnimations: disableAnimations),
    child: UndoStay(
      duration: undoStay,
      child: DoubleTapGuard(
        child: textDirection == null
            ? app!
            : Directionality(textDirection: textDirection, child: app!),
      ),
    ),
  ),
  home: Scaffold(body: child),
);

/// Long enough for a message, a sheet or a page to come or go. With a message with Undo on screen,
/// settling would wait until its time is over.
Future<void> pumpMessage(WidgetTester tester) async {
  await tester.pump();
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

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

/// The S23 screen the UI review used: 1080 x 2340 px at 2.625, about 411 x 891 dp.
void useS23Window(WidgetTester tester) =>
    usePhoneWindow(tester, size: const Size(1080 / 2.625, 2340 / 2.625), pixelRatio: 2.625);

/// Checks that [text] is drawn whole: not wrapped onto more lines than it has, not cut off or
/// faded, and inside the button or box [within] (when given).
void expectTextWhole(WidgetTester tester, Finder text, {Finder? within}) {
  final paragraph = tester.renderObject<RenderParagraph>(text);
  final widestLine = paragraph.getMaxIntrinsicWidth(double.infinity);
  expect(paragraph.size.width, greaterThanOrEqualTo(widestLine - 0.5), reason: 'text was cut');
  final lineCount = paragraph.text.toPlainText().split('\n').length;
  final lineHeight = paragraph.getMaxIntrinsicHeight(double.infinity) / lineCount;
  expect(paragraph.size.height, lessThan(lineHeight * (lineCount + 0.5)), reason: 'text wrapped');
  if (within != null) {
    final box = tester.getRect(within);
    final drawn = tester.getRect(text);
    expect(
      box.left <= drawn.left + 0.5 && drawn.right <= box.right + 0.5,
      isTrue,
      reason: 'text pokes out of its box',
    );
  }
}
