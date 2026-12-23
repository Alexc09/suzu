import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/glass/glass.dart';
import 'package:music_player/core/widgets/app_menu.dart';
import 'package:music_player/core/widgets/app_menu_layout.dart';

import '../double_tap.dart';
import '../ui_test_kit.dart';

const _screen = Size(360, 780);
const _menu = Size(200, 160);

Rect _rest(Rect spot, {double bars = 136, TextDirection direction = TextDirection.ltr}) =>
    menuRestingPlace(
      screen: _screen,
      spot: spot,
      menu: _menu,
      topInset: 36,
      barsHeight: bars,
      textDirection: direction,
    );

Rect _pane(WidgetTester tester) => tester.getRect(find.byType(GlassPane));

void main() {
  setUpAll(loadAppFonts);

  test('it rests 6 below its button, end edges lined up, at least 12 from the side', () {
    final rest = _rest(const Rect.fromLTWH(304, 46, 44, 44));
    expect(rest.topRight, const Offset(348, 96));
    expect(_rest(const Rect.fromLTWH(312, 46, 48, 44)).right, 348);
    expect(
      _rest(const Rect.fromLTWH(12, 46, 44, 44), direction: TextDirection.rtl).topLeft,
      const Offset(12, 96),
    );
  });

  test('it opens upwards when it would reach the bars, and stays on the screen', () {
    expect(_rest(const Rect.fromLTWH(304, 500, 48, 48)).bottom, 494);
    // No room above or below: over the spot, on the screen.
    final tight = menuRestingPlace(
      screen: const Size(780, 200),
      spot: const Rect.fromLTWH(700, 90, 48, 48),
      menu: _menu,
      topInset: 24,
      barsHeight: 60,
      textDirection: TextDirection.ltr,
    );
    expect(tight.top, 32);
    expect(tight.bottom, 192);
  });

  Future<({List<String> picked, Finder button})> pumpPage(WidgetTester tester) async {
    usePhoneWindow(tester);
    final picked = <String>[];
    await tester.pumpWidget(
      themedApp(
        Scaffold(
          body: Stack(
            children: [
              Positioned(
                right: 12,
                top: 46,
                child: Builder(
                  builder: (buttonContext) => IconButton(
                    icon: const Icon(Icons.more_vert),
                    onPressed: () => showAppMenu(buttonContext, [
                      AppMenuItem(
                        icon: Icons.edit,
                        label: 'Rename',
                        onSelected: () => picked.add('Rename'),
                      ),
                      const AppMenuDivider(),
                      AppMenuItem(
                        icon: Icons.settings,
                        label: 'Settings',
                        onSelected: () => picked.add('Settings'),
                      ),
                    ]),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                top: 400,
                child: TextButton(
                  onPressed: () => picked.add('under'),
                  child: const Text('Under the menu'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return (picked: picked, button: find.byIcon(Icons.more_vert));
  }

  testWidgets('it grows out of its button and runs the picked choice', (tester) async {
    final page = await pumpPage(tester);
    final button = tester.getRect(find.byType(IconButton));
    await tester.tap(page.button);
    await tester.pump();
    expect(_pane(tester), button);
    await tester.pump(const Duration(milliseconds: 40));
    final growing = _pane(tester);
    expect(growing.height, greaterThan(button.height));
    expect(growing.height, lessThan(125));
    await tester.pumpAndSettle();

    final open = _pane(tester);
    // Two choices of 48, a 13 high divider and 8 above and below.
    expect(open.size, const Size(200, 48 + 13 + 48 + 16));
    expect(open.right, button.right);
    expect(open.top, button.bottom + 6);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(page.picked, ['Settings']);
    expect(find.byType(GlassPane), findsNothing);
  });

  testWidgets('a tap outside only closes it; Back closes it too', (tester) async {
    final page = await pumpPage(tester);
    await tester.tap(page.button);
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getCenter(find.text('Under the menu')));
    await tester.pumpAndSettle();
    expect(page.picked, isEmpty);
    expect(find.text('Rename'), findsNothing);

    await tester.tap(page.button);
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Rename'), findsNothing);
    expect(page.button, findsOneWidget);
  });

  testWidgets('the second tap of a double tap does not press the page below', (tester) async {
    final page = await pumpPage(tester);
    final under = tester.getCenter(find.text('Under the menu'));
    await tester.tap(page.button);
    await tester.pumpAndSettle();
    await doubleTapAt(tester, under);
    await tester.pumpAndSettle();
    expect(find.text('Rename'), findsNothing);
    expect(page.picked, isEmpty);
    await tester.tapAt(under);
    expect(page.picked, ['under']);
  });

  testWidgets('closing half-way goes back into the button without a jump', (tester) async {
    final page = await pumpPage(tester);
    final button = tester.getRect(find.byType(IconButton));
    await tester.tap(page.button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final before = _pane(tester);
    await tester.tapAt(const Offset(20, 700));
    await tester.pump();
    expect((_pane(tester).height - before.height).abs(), lessThan(1));
    await tester.pump(const Duration(milliseconds: 20));
    expect(_pane(tester).height, lessThan(before.height));
    expect(_pane(tester).bottom, greaterThanOrEqualTo(button.bottom));
    await tester.pumpAndSettle();
    expect(find.byType(GlassPane), findsNothing);
  });
}
