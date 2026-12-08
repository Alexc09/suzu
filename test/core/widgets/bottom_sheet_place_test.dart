import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/glass/glass.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/app_menu.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';
import 'package:music_player/core/widgets/fading_scroll_edges.dart';

import '../ui_test_kit.dart';

final _glass = find.byWidgetPredicate(
  (widget) => widget is GlassPane && widget.kind == GlassKind.sheet,
);

void main() {
  setUpAll(loadAppFonts);

  Future<Size> open(
    WidgetTester tester, {
    double systemBar = 0,
    double contentHeight = 80,
    double keyboard = 0,
  }) async {
    usePhoneWindow(tester);
    final ratio = tester.view.devicePixelRatio;
    tester.view.padding = FakeViewPadding(bottom: systemBar * ratio);
    tester.view.viewInsets = FakeViewPadding(bottom: keyboard * ratio);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      themedApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showAppBottomSheet<void>(
              context: context,
              builder: (_) => BottomSheetFrame(
                title: 'Pick one',
                footer: const SizedBox(key: Key('footer'), height: 48),
                child: SizedBox(key: const Key('content'), height: contentHeight),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return tester.view.physicalSize / ratio;
  }

  testWidgets('open sheets and menus turn dark with the phone', (tester) async {
    usePhoneWindow(tester);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    Widget button(String label, void Function(BuildContext context) onPressed) => Builder(
      builder: (context) => TextButton(onPressed: () => onPressed(context), child: Text(label)),
    );
    final menuButton = button(
      'open menu',
      (context) => showAppMenu(context, [
        AppMenuItem(icon: AppIcons.check, label: 'Choice', onSelected: () {}),
      ]),
    );
    final secondSheetButton = button(
      'open second',
      (context) => showAppBottomSheet<void>(
        context: context,
        builder: (_) => BottomSheetFrame(title: 'Second', child: menuButton),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(AppThemeChoice.system, Brightness.light),
        darkTheme: buildAppTheme(AppThemeChoice.system, Brightness.dark),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: button(
            'open first',
            (context) => showAppBottomSheet<void>(
              context: context,
              builder: (_) => BottomSheetFrame(title: 'First', child: secondSheetButton),
            ),
          ),
        ),
      ),
    );
    for (final label in ['open first', 'open second', 'open menu']) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }
    Brightness brightnessAt(String text) =>
        Theme.of(tester.element(find.text(text))).colorScheme.brightness;
    for (final text in ['First', 'Second', 'Choice']) {
      expect(brightnessAt(text), Brightness.light, reason: text);
    }
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    for (final text in ['First', 'Second', 'Choice']) {
      expect(brightnessAt(text), Brightness.dark, reason: text);
    }
  });

  testWidgets('a sheet is glass, 8 from the sides and the bottom', (tester) async {
    final screen = await open(tester, systemBar: 24);
    final sheet = tester.getRect(_glass);
    expect(sheet.left, 8);
    expect(sheet.right, screen.width - 8);
    expect(sheet.bottom, screen.height - 8);
    // Under the buttons: 4 + the body's 16 + the sheet's 12.
    expect(sheet.bottom - tester.getRect(find.byKey(const Key('footer'))).bottom, 32);
  });

  testWidgets('its buttons stay clear of a phone with three navigation buttons', (tester) async {
    final screen = await open(tester, systemBar: 48);
    expect(
      tester.getRect(find.byKey(const Key('footer'))).bottom,
      lessThanOrEqualTo(screen.height - 48),
    );
  });

  testWidgets('it sits 8 above the keyboard', (tester) async {
    final screen = await open(tester, keyboard: 300);
    expect(tester.getRect(_glass).bottom, screen.height - 300 - 8);
  });

  testWidgets('a long one is 86% of the screen high, and fades out above its buttons', (
    tester,
  ) async {
    final screen = await open(tester, contentHeight: 3000);
    expect(tester.getRect(_glass).height, moreOrLessEquals(screen.height * 0.86, epsilon: 0.5));
    final edges = tester.widget<FadingScrollEdges>(find.byType(FadingScrollEdges));
    expect((edges.hasTop, edges.hasBottom), (true, true));

    await tester.drag(find.byType(FadingScrollEdges), const Offset(0, -4000));
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byKey(const Key('content'))).bottom,
      lessThanOrEqualTo(tester.getRect(find.byKey(const Key('footer'))).top),
      reason: 'the end can be scrolled clear of the buttons',
    );
  });
}
