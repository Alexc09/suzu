import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/app_navigation.dart';
import 'package:music_player/app/wiring/source_code_link.dart';
import 'package:music_player/features/settings/about_page.dart';
import 'package:music_player/features/settings/open_source_sheet.dart';

import '../../core/ui_test_kit.dart';

const String _notOpened = 'No app could open github.com/Alexc09/suzu';

void main() {
  /// Opens the sheet, taps "Open the code" and gives the pages that [open] was asked for.
  Future<List<Uri>> tapOpenTheCode(WidgetTester tester, Future<bool> Function() open) async {
    usePhoneWindow(tester);
    final asked = <Uri>[];
    final rootKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sourceCodeLinkOverride,
          rootNavigatorKeyProvider.overrideWithValue(rootKey),
          webPageOpenerProvider.overrideWithValue((page) {
            asked.add(page);
            return open();
          }),
        ],
        child: themedApp(
          Navigator(
            key: rootKey,
            onGenerateRoute: (_) => MaterialPageRoute<void>(
              builder: (_) => Scaffold(
                body: Builder(
                  builder: (context) => TextButton(
                    onPressed: () => showOpenSourceSheet(context),
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(asked, isEmpty);
    await tester.tap(find.text('Open the code'));
    await tester.pumpAndSettle();
    return asked;
  }

  testWidgets('"Open the code" opens the page of the code in the browser', (tester) async {
    final asked = await tapOpenTheCode(tester, () async => true);
    expect(asked, [Uri.parse('https://github.com/Alexc09/suzu')]);
    expect(find.text(_notOpened), findsNothing);
  });

  testWidgets('says so with the address when the phone has no browser', (tester) async {
    await tapOpenTheCode(tester, () async => false);
    expect(find.text(_notOpened), findsOneWidget);
  });

  testWidgets('says so too when Android refuses', (tester) async {
    await tapOpenTheCode(tester, () async => throw PlatformException(code: 'ACTIVITY_NOT_FOUND'));
    expect(find.text(_notOpened), findsOneWidget);
  });

  testWidgets('"Privacy policy" in About opens its page, and says so when nothing can', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final asked = <Uri>[];
    var hasBrowser = true;
    final rootKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          privacyPolicyLinkOverride,
          rootNavigatorKeyProvider.overrideWithValue(rootKey),
          webPageOpenerProvider.overrideWithValue((page) async {
            asked.add(page);
            return hasBrowser;
          }),
        ],
        child: themedApp(
          Navigator(
            key: rootKey,
            onGenerateRoute: (_) => MaterialPageRoute<void>(builder: (_) => const AboutPage()),
          ),
        ),
      ),
    );
    await tester.scrollUntilVisible(find.text('Privacy policy'), 300);
    await tester.tap(find.text('Privacy policy'));
    await tester.pumpAndSettle();
    expect(asked, [Uri.parse('https://www.usesuzu.com/privacy')]);
    expect(find.textContaining('No app could open'), findsNothing);
    hasBrowser = false;
    await tester.tap(find.text('Privacy policy'));
    await tester.pumpAndSettle();
    expect(find.text('No app could open www.usesuzu.com/privacy'), findsOneWidget);
  });
}
