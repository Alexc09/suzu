import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/shell/app_shell.dart';
import 'package:music_player/app/shell/main_tab.dart';

import '../core/double_tap.dart';
import '../core/ui_test_kit.dart';

/// Every page has a button in the same place, which opens the next page.
Route<void> _page(int number) => MaterialPageRoute<void>(
  builder: (context) => Center(
    child: TextButton(
      onPressed: () => Navigator.of(context).push(_page(number + 1)),
      child: Text('page $number'),
    ),
  ),
);

Route<void> _tabRoute(
  RouteSettings settings, {
  required MainTab tab,
  required ScrollController rootScrollController,
}) => _page(1);

void main() {
  testWidgets('a double tap in a tab opens one page, not what lies there on it', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      ProviderScope(child: themedApp(const AppShell(tabRouteBuilder: _tabRoute))),
    );
    await tester.pumpAndSettle();
    await doubleTap(tester, find.text('page 1'));
    await tester.pumpAndSettle();
    expect(find.text('page 2'), findsOneWidget);
  });
}
