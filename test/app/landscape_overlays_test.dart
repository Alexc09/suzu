import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/shell/app_shell.dart';
import 'package:music_player/app/shell/main_tab.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_color_theme.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/app_nav_rail.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';
import 'package:music_player/core/widgets/song_menu.dart';
import 'package:music_player/core/widgets/undo_snackbar.dart';
import 'package:music_player/features/playlists/playlist_widgets.dart';

import '../core/ui_test_kit.dart';

/// Landscape on a Galaxy S23 (2340 × 1080 px at 2.625): the camera cutout at the left
/// (137 px), the status bar at the top and the gesture bar at the bottom. Review R2-F03
/// (snackbars over the rail), R2-F04 (song menu cut off above the mini player) and R2-F05
/// (the dim layer of sheets missing the strip left of the rail).

const _pixelRatio = 2.625;
const _insets = FakeViewPadding(left: 137, top: 90, bottom: 63);
const _miniPlayerKey = ValueKey('mini player');
const _menuLabels = [
  'Play next',
  'Add to end of queue',
  'Add to playlist…',
  'Go to album',
  'Go to artist',
  'Edit tags',
  'Delete from phone',
];

/// How a row opens its menu: the song menu, or the playlists' menu (showAnchoredMenu).
var _openMenu = _openSongMenu;

Future<void> _openSongMenu(BuildContext rowContext) => showSongMenu(rowContext, [
  for (final label in _menuLabels)
    SongMenuItem(icon: Icons.circle, label: label, onSelected: () {}),
]);

Future<void> _openPlaylistMenu(BuildContext rowContext) => showAnchoredMenu(rowContext, [
  for (final label in _menuLabels) (icon: Icons.circle, label: label, onSelected: () {}),
]);

Route<void> _tabRoute(
  RouteSettings settings, {
  required MainTab tab,
  required ScrollController rootScrollController,
}) => MaterialPageRoute<void>(
  settings: settings,
  builder: (context) => Scaffold(
    body: ListView(
      children: [
        TextButton(
          onPressed: () => showAppSnackBar(context, message: 'Exported “Made-up list”'),
          child: const Text('Snackbar'),
        ),
        TextButton(
          onPressed: () => showAppBottomSheet<void>(
            context: context,
            builder: (_) => const BottomSheetFrame(title: 'Made-up sheet', child: SizedBox()),
          ),
          child: const Text('Sheet'),
        ),
        for (var i = 0; i < 12; i++)
          Builder(
            builder: (rowContext) =>
                ListTile(title: Text('Row $i'), onTap: () => _openMenu(rowContext)),
          ),
      ],
    ),
  ),
);

Future<void> _pumpLandscapeShell(WidgetTester tester) async {
  tester.view.physicalSize = const Size(2340, 1080);
  tester.view.devicePixelRatio = _pixelRatio;
  tester.view.padding = _insets;
  tester.view.viewPadding = _insets;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        theme: buildAppTheme(AppColorTheme.tonal, Brightness.light),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const AppShell(
          miniPlayer: SizedBox(key: _miniPlayerKey, height: AppSizes.miniPlayerHeight),
          tabRouteBuilder: _tabRoute,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('a snackbar starts right of the navigation rail', (tester) async {
    await _pumpLandscapeShell(tester);
    await tester.tap(find.text('Snackbar'));
    await tester.pumpAndSettle();

    final rail = tester.getRect(find.byType(AppNavRail));
    expect(tester.getRect(find.byType(SnackBar)).left, greaterThanOrEqualTo(rail.right));
    // The rail's last item stays visible and tappable.
    final search = find.descendant(of: find.byType(AppNavRail), matching: find.text('Search'));
    final hits = tester.hitTestOnBinding(tester.getCenter(search)).path.map((e) => e.target);
    expect(hits.toSet().intersection(tester.renderObjectList(search).toSet()), isNotEmpty);
  });

  for (final (name, opener) in [
    ('song menu', _openSongMenu),
    ('playlist menu', _openPlaylistMenu),
  ]) {
    testWidgets('a $name opened low on the screen shows every item whole', (tester) async {
      _openMenu = opener;
      addTearDown(() => _openMenu = _openSongMenu);
      await _pumpLandscapeShell(tester);
      final miniPlayerTop = tester.getTopLeft(find.byKey(_miniPlayerKey)).dy;
      // The lowest row still above the mini player.
      var lowest = find.text('Row 0');
      for (var i = 0; i < 12; i++) {
        final row = find.text('Row $i');
        if (row.evaluate().isNotEmpty && tester.getRect(row).bottom < miniPlayerTop) lowest = row;
      }
      await tester.tap(lowest);
      await tester.pumpAndSettle();

      final menu = tester.getRect(
        find
            .ancestor(of: find.text('Play next'), matching: find.byType(SingleChildScrollView))
            .first,
      );
      final screen = tester.view.physicalSize / _pixelRatio;
      expect(menu.bottom, lessThanOrEqualTo(screen.height));
      for (final label in _menuLabels) {
        final item = tester.getRect(find.text(label));
        expect(item.top >= menu.top && item.bottom <= menu.bottom, isTrue, reason: '$label is cut');
        final hits = tester.hitTestOnBinding(item.center).path.map((e) => e.target).toSet();
        expect(
          hits.intersection(tester.renderObjectList(find.byKey(_miniPlayerKey)).toSet()),
          isEmpty,
          reason: 'the mini player is over $label',
        );
      }
    });
  }

  testWidgets('the dim layer of a sheet covers the whole screen', (tester) async {
    await _pumpLandscapeShell(tester);
    // The pages keep clear of the cutout (the theme's page transition guards every page)…
    final cutout = _insets.left / _pixelRatio;
    expect(tester.getRect(find.byType(AppNavRail)).left, greaterThanOrEqualTo(cutout));
    await tester.tap(find.text('Sheet'));
    await tester.pumpAndSettle();

    // …but the dim layer over them reaches the screen edge.
    final barrier = tester.getRect(find.byType(ModalBarrier).last);
    final screen = tester.view.physicalSize / _pixelRatio;
    expect(barrier.left, 0);
    expect(barrier.width, screen.width);
    // The sheet itself stays clear of the cutout.
    expect(tester.getRect(find.byType(BottomSheetFrame)).left, greaterThanOrEqualTo(cutout));
  });
}
