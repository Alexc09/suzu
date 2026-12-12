import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/brand_colors.dart';
import 'package:music_player/core/widgets/app_top_bar.dart';
import 'package:music_player/core/widgets/suzu_icon.dart';
import 'package:music_player/core/widgets/suzu_wordmark.dart';
import 'package:music_player/features/onboarding/welcome_step.dart';
import 'package:music_player/features/settings/about_page.dart';
import 'package:music_player/features/settings/credits.dart';
import 'package:music_player/features/settings/settings_ports.dart';
import 'package:music_player/features/settings/whats_new/whats_new.dart';

import '../ui_test_kit.dart';

/// The icon and the wordmark "Suzu" where they show: the top of Home, Welcome and About, light,
/// dark and at 200% text. Regenerate with `flutter test --update-goldens test/core/goldens` and
/// look at every changed pixel before keeping the new file.
void main() {
  setUpAll(loadAppFonts);

  String file(String place, String variant) =>
      'brand_${place}_${variant.replaceAll('%', '').replaceAll(' ', '_')}.png';

  Color wordmarkColour(WidgetTester tester) => tester
      .widget<Text>(find.descendant(of: find.byType(SuzuWordmark), matching: find.byType(Text)))
      .style!
      .color!;

  for (final variant in themeVariants) {
    testWidgets('Home top bar · ${variant.name}', (tester) async {
      usePhoneWindow(tester, size: const Size(412, 120));
      await tester.pumpWidget(
        themedApp(
          const Align(
            alignment: Alignment.topCenter,
            child: AppTopBar(showsWordmark: true, buttons: TopBarButtons.main),
          ),
          brightness: variant.brightness,
          textScale: variant.textScale,
          disableAnimations: true,
        ),
      );
      await tester.pump();
      expect(find.text('Suzu'), findsOneWidget);
      expect(wordmarkColour(tester), BrandColors.wordmarkFor(variant.brightness));
      await expectLater(find.byType(MaterialApp), matchesGoldenFile(file('home', variant.name)));
    });

    testWidgets('Welcome · ${variant.name}', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        themedApp(
          WelcomeStep(onStart: () {}),
          brightness: variant.brightness,
          textScale: variant.textScale,
          disableAnimations: true,
        ),
      );
      await tester.pump();
      expect(find.byType(SuzuIcon), findsOneWidget);
      expect(find.text('Suzu'), findsOneWidget);
      expect(wordmarkColour(tester), BrandColors.wordmarkFor(variant.brightness));
      // Side by side: the wordmark is right of the icon, centred on it.
      final icon = tester.getRect(find.byType(SuzuIcon));
      final wordmark = tester.getRect(find.byType(SuzuWordmark));
      expect(wordmark.left, greaterThan(icon.right));
      expect((wordmark.center.dy - icon.center.dy).abs(), lessThan(1));
      await expectLater(find.byType(MaterialApp), matchesGoldenFile(file('welcome', variant.name)));
    });

    testWidgets('About · ${variant.name}', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appVersionProvider.overrideWithValue('1.1.0'),
            libraryCreditsProvider.overrideWith((ref) => const <LibraryCredit>[]),
            whatsNewProvider.overrideWith((ref) => const <WhatsNewRelease>[]),
          ],
          child: themedApp(
            const AboutPage(),
            brightness: variant.brightness,
            textScale: variant.textScale,
            disableAnimations: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SuzuIcon), findsOneWidget);
      expect(find.text('Suzu'), findsOneWidget);
      expect(find.text('Version 1.1.0'), findsOneWidget);
      expect(wordmarkColour(tester), BrandColors.wordmarkFor(variant.brightness));
      final wordmark = tester.getRect(find.byType(SuzuWordmark));
      expect(tester.getRect(find.byType(SuzuIcon)).bottom, lessThan(wordmark.top));
      expect(wordmark.bottom, lessThan(tester.getRect(find.text('Version 1.1.0')).top));
      await expectLater(find.byType(MaterialApp), matchesGoldenFile(file('about', variant.name)));
    });
  }

  testWidgets('A screen reader reads the wordmark as "Suzu"', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(themedApp(WelcomeStep(onStart: () {})));
    await tester.pump();
    expect(find.bySemanticsLabel('Suzu'), findsOneWidget);
    handle.dispose();
  });
}
