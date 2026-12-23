import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/shell/app_shell.dart';
import 'package:music_player/app/shell/main_tab.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/widgets/app_bottom_nav.dart';
import 'package:music_player/core/widgets/app_nav_rail.dart';
import 'package:music_player/core/widgets/tab_page_scaffold.dart';

import '../core/ui_test_kit.dart';

/// Review R1-D08: in landscape the top bar, the Library tabs, the mini player and the bottom
/// navigation left room for about one song row. A Galaxy S23 (2340 × 1080 px at 2.625) with
/// gesture navigation: status bar 90 px, gesture bar 63 px.

const _pixelRatio = 2.625;
const _bars = FakeViewPadding(top: 90, bottom: 63);
const _miniPlayerKey = ValueKey('mini player');
const _tabsHeaderHeight = 48.0;
const _tabsKey = ValueKey('tabs');

void _useWindow(WidgetTester tester, Size physical) {
  tester.view.physicalSize = physical;
  tester.view.devicePixelRatio = _pixelRatio;
  tester.view.padding = _bars;
  tester.view.viewPadding = _bars;
  addTearDown(tester.view.reset);
}

/// A Library-like page: the top bar, a pinned row of tabs, then song rows.
Route<void> _tabRoute(
  RouteSettings settings, {
  required MainTab tab,
  required ScrollController rootScrollController,
}) => MaterialPageRoute<void>(
  settings: settings,
  builder: (context) => TabPageScaffold(
    title: tab.name,
    scrollController: rootScrollController,
    slivers: [
      const TabPagePinnedHeader(
        child: SizedBox(key: _tabsKey, height: _tabsHeaderHeight),
      ),
      SliverList.list(
        children: [
          for (var i = 0; i < 20; i++)
            SizedBox(height: AppSizes.songRowMinHeight, child: Text('${tab.name} row $i')),
        ],
      ),
    ],
  ),
);

Future<void> _pumpShell(
  WidgetTester tester, {
  Widget miniPlayer = const SizedBox(key: _miniPlayerKey, height: AppSizes.miniPlayerHeight),
}) async {
  await tester.pumpWidget(
    ProviderScope(
      child: themedApp(AppShell(miniPlayer: miniPlayer, tabRouteBuilder: _tabRoute)),
    ),
  );
  await tester.pumpAndSettle();
}

/// How many rows show whole between the pinned tabs and the mini player.
int _wholeRows(WidgetTester tester, String tabName) {
  final top = tester.getBottomLeft(find.byKey(_tabsKey).first).dy;
  final bottom = tester.getTopLeft(find.byKey(_miniPlayerKey)).dy;
  var count = 0;
  for (var i = 0; i < 20; i++) {
    final row = find.text('$tabName row $i');
    if (row.evaluate().isEmpty) continue;
    final rect = tester.getRect(row);
    if (rect.top >= top && rect.top + AppSizes.songRowMinHeight <= bottom) count++;
  }
  return count;
}

void main() {
  setUpAll(loadAppFonts);

  for (final isUprightFirst in [true, false]) {
    testWidgets('Back after the phone turned closes the page (upright first: $isUprightFirst)', (
      tester,
    ) async {
      const upright = Size(1080, 2340);
      final sideways = upright.flipped;
      _useWindow(tester, isUprightFirst ? upright : sideways);
      await _pumpShell(tester);
      final context = tester.element(find.text('home row 0'));
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const Center(child: Text('opened page'))));
      await tester.pumpAndSettle();

      tester.view.physicalSize = isUprightFirst ? sideways : upright;
      await tester.pumpAndSettle();
      expect(find.text('opened page'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('opened page'), findsNothing);
      expect(find.text('home row 0'), findsOneWidget);
    });
  }

  testWidgets('landscape: a navigation rail at the side, and at least 2 whole rows show', (
    tester,
  ) async {
    _useWindow(tester, const Size(2340, 1080));
    await _pumpShell(tester);

    expect(find.byType(AppNavRail), findsOneWidget);
    expect(find.byType(AppBottomNav), findsNothing);
    expect(_wholeRows(tester, 'home'), greaterThanOrEqualTo(2));
    final rail = tester.getRect(find.byType(AppNavRail));
    expect(tester.getRect(find.byKey(_miniPlayerKey)).left, greaterThanOrEqualTo(rail.right));

    await tester.tap(find.text('Library'));
    await tester.pumpAndSettle();
    expect(find.text('library row 0'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final size in const [Size(1080, 2340), Size(2340, 1080)]) {
    testWidgets('a screen reader gets the mini player at its own size ($size)', (tester) async {
      final semantics = tester.ensureSemantics();
      _useWindow(tester, size);
      await _pumpShell(
        tester,
        miniPlayer: Semantics(
          button: true,
          label: 'Open Now playing',
          child: const SizedBox(
            key: _miniPlayerKey,
            width: double.infinity,
            height: AppSizes.miniPlayerHeight,
          ),
        ),
      );
      final node = find.semantics.byLabel('Open Now playing').evaluate().single;
      expect(node.rect.height, AppSizes.miniPlayerHeight);
      semantics.dispose();
    });
  }

  testWidgets('landscape: a screen reader can change the tab', (tester) async {
    final semantics = tester.ensureSemantics();
    _useWindow(tester, const Size(2340, 1080));
    await _pumpShell(tester);
    for (final tab in ['Home', 'Library', 'Playlists']) {
      expect(find.semantics.byLabel(RegExp(tab)), findsAtLeast(1));
    }
    semantics.dispose();
  });

  testWidgets('portrait keeps the bottom navigation', (tester) async {
    _useWindow(tester, const Size(1080, 2340));
    await _pumpShell(tester);

    expect(find.byType(AppBottomNav), findsOneWidget);
    expect(find.byType(AppNavRail), findsNothing);
    expect(_wholeRows(tester, 'home'), greaterThanOrEqualTo(7));
  });
}
