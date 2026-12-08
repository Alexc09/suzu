import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/shell/app_shell.dart';
import 'package:music_player/app/shell/main_tab.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';

/// Sheets opened from a tab page cover the mini player and the nav bar, so every row can be
/// reached and the pinned buttons show (review R1-D01, R1-D04). Phone sizes: 1080 × 2340 px at
/// 2.625, portrait and landscape.

const _pixelRatio = 2.625;
const _portrait = Size(1080, 2340);
const _landscape = Size(2340, 1080);
const _rowCount = 6;
const _miniPlayerKey = ValueKey('mini player');

void _useWindow(WidgetTester tester, Size physical) {
  tester.view.physicalSize = physical;
  tester.view.devicePixelRatio = _pixelRatio;
  addTearDown(tester.view.reset);
}

Future<void> _pumpShell(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        theme: buildAppTheme(AppThemeChoice.system, Brightness.light),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: AppShell(
          miniPlayer: GestureDetector(
            key: _miniPlayerKey,
            behavior: HitTestBehavior.opaque,
            onTap: () {},
            child: const SizedBox(height: 64),
          ),
          tabRouteBuilder: _tabRoute,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Route<void> _tabRoute(
  RouteSettings settings, {
  required MainTab tab,
  required ScrollController rootScrollController,
}) => MaterialPageRoute<void>(
  settings: settings,
  builder: (context) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () => showAppBottomSheet<void>(
          context: context,
          builder: (_) => BottomSheetFrame(
            title: 'Add to playlist',
            subtitle: 'A made-up song',
            footer: TextButton(onPressed: () {}, child: const Text('Done')),
            child: Column(
              children: [
                for (var i = 0; i < _rowCount; i++)
                  ListTile(title: Text('Row $i'), subtitle: const Text('5 songs'), onTap: () {}),
              ],
            ),
          ),
        ),
        child: Text('Open ${tab.name}'),
      ),
    ),
  ),
);

/// [finder]'s centre is on screen and a tap there reaches it, not the bars.
void _expectReachable(WidgetTester tester, Finder finder) {
  final centre = tester.getCenter(finder);
  final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
  expect(centre.dy, lessThan(screen.height), reason: '$finder is below the screen');
  final hits = tester.hitTestOnBinding(centre).path.map((entry) => entry.target).toSet();
  final targets = tester.renderObjectList(finder).toSet();
  expect(hits.intersection(targets), isNotEmpty, reason: '$finder is covered');
  final miniPlayer = tester.renderObjectList(find.byKey(_miniPlayerKey)).toSet();
  expect(hits.intersection(miniPlayer), isEmpty, reason: 'the mini player is over $finder');
}

Future<void> _openSheet(WidgetTester tester) async {
  await tester.tap(find.text('Open home'));
  await tester.pumpAndSettle();
}

void main() {
  for (final (name, size) in [('portrait', _portrait), ('landscape', _landscape)]) {
    testWidgets('$name: every row and the pinned button can be reached above the bars', (
      tester,
    ) async {
      _useWindow(tester, size);
      await _pumpShell(tester);
      await _openSheet(tester);

      _expectReachable(tester, find.text('Done'));
      // The sheet covers the bars, so their space goes to the rows: at least two rows show at
      // once even in landscape (before, about half a row did).
      final rows = tester.getSize(find.byType(Scrollable).last).height;
      final rowHeight = tester.getSize(find.byType(ListTile).first).height;
      expect(rows, greaterThanOrEqualTo(2 * rowHeight));
      final miniPlayerHits = tester
          .hitTestOnBinding(tester.getCenter(find.byKey(_miniPlayerKey)))
          .path
          .map((entry) => entry.target)
          .toSet();
      expect(
        miniPlayerHits.intersection(tester.renderObjectList(find.byKey(_miniPlayerKey)).toSet()),
        isEmpty,
        reason: 'the sheet and its scrim cover the mini player',
      );
      for (var i = 0; i < _rowCount; i++) {
        final row = find.text('Row $i');
        await tester.scrollUntilVisible(row, 50, scrollable: find.byType(Scrollable).last);
        _expectReachable(tester, row);
      }
      _expectReachable(tester, find.text('Done'));
    });
  }

  testWidgets('the height limit follows a rotation with the sheet open', (tester) async {
    _useWindow(tester, _landscape);
    await _pumpShell(tester);
    await _openSheet(tester);
    final landscapeHeight = tester.getSize(find.byType(BottomSheetFrame)).height;

    tester.view.physicalSize = _portrait;
    await tester.pumpAndSettle();
    final portraitHeight = tester.getSize(find.byType(BottomSheetFrame)).height;
    expect(portraitHeight, greaterThan(landscapeHeight));
    // Six rows fit on a phone in portrait: nothing to scroll.
    for (var i = 0; i < _rowCount; i++) {
      _expectReachable(tester, find.text('Row $i'));
    }
  });
}
