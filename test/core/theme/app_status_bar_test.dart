import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_status_bar.dart';

import '../ui_test_kit.dart';

/// The status bar icons follow the screen: after a page with light icons (Now playing's Blurred
/// cover style) closes, a light screen gets its dark icons back (design review C01).
void main() {
  Future<void> pumpApp(WidgetTester tester, Brightness brightness) => tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(brightness: brightness),
      builder: (context, child) => AppStatusBarStyle(child: child!),
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AnnotatedRegion<SystemUiOverlayStyle>(
                value: statusBarStyleOver(Brightness.dark),
                child: const Scaffold(body: Text('Blurred cover')),
              ),
            ),
          ),
          child: const Text('open'),
        ),
      ),
    ),
  );

  Brightness? shownIcons() => SystemChrome.latestStyle?.statusBarIconBrightness;

  testWidgets('light theme: dark icons, light over the blur, dark again after it', (tester) async {
    usePhoneWindow(tester);
    await pumpApp(tester, Brightness.light);
    await tester.pumpAndSettle();
    expect(shownIcons(), Brightness.dark);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(shownIcons(), Brightness.light);

    Navigator.of(tester.element(find.text('Blurred cover'))).pop();
    await tester.pumpAndSettle();
    expect(shownIcons(), Brightness.dark);
  });

  testWidgets('dark theme: light icons', (tester) async {
    usePhoneWindow(tester);
    await pumpApp(tester, Brightness.dark);
    await tester.pumpAndSettle();
    expect(shownIcons(), Brightness.light);
  });
}
