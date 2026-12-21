import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/shell/app_shell.dart';
import 'package:music_player/app/shell/main_tab.dart';
import 'package:music_player/app/wiring/app_navigation.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/navigation/shell_routes.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/core/widgets/tab_page_scaffold.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/search/search_lyrics_source.dart';
import 'package:music_player/features/search/search_page.dart';
import 'package:music_player/features/search/search_result_rows.dart';

import '../core/ui_test_kit.dart';
import '../data/test_kit.dart';
import '../features/playlists/playlist_test_kit.dart' show closeDatabase;
import '../features/search/search_test_kit.dart';

/// The system bar at the bottom of the made-up phone, in dp.
const double _systemBar = 48;

/// Android's keyboard over the made-up phone: [height] dp high. Flutter's padding is what the
/// keyboard leaves of the system bar, so it shrinks on each frame of the keyboard's last 48 dp.
void _setKeyboard(WidgetTester tester, double height) {
  final ratio = tester.view.devicePixelRatio;
  tester.view.viewInsets = FakeViewPadding(bottom: height * ratio);
  tester.view.padding = FakeViewPadding(
    top: 40 * ratio,
    bottom: (_systemBar - height).clamp(0, _systemBar) * ratio,
  );
}

/// The keyboard's slide on Search (phone trace 2026-12-21: 4 frames of about 40 ms at its end,
/// while the keyboard passed the system bar). Each frame changed the bottom padding, so the
/// shell, every tab's page and the results were built again on each of those frames.
void main() {
  setUpAll(loadAppFonts);

  testWidgets('the keyboard sliding away on Search rebuilds no page, shell or result row', (
    tester,
  ) async {
    usePhoneWindow(tester);
    addTearDown(tester.view.resetViewInsets);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    final ratio = tester.view.devicePixelRatio;
    tester.view.viewPadding = FakeViewPadding(top: 40 * ratio, bottom: _systemBar * ratio);
    _setKeyboard(tester, 0);
    final db = inMemoryDatabase();
    await tester.runAsync(
      () => seedSongs(db, [for (var i = 1; i <= 40; i++) scannedSong(i, title: 'Lantern $i')]),
    );
    addTearDown(() => closeDatabase(tester, db));
    Route<void> routes(
      RouteSettings settings, {
      required MainTab tab,
      required ScrollController rootScrollController,
    }) => MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => settings.name == ShellRoutes.search
          ? const SearchPage()
          : TabPageScaffold(
              title: tab.name,
              slivers: [
                SliverList.builder(
                  itemCount: 100,
                  itemBuilder: (_, i) => ListTile(title: Text('Row $i')),
                ),
              ],
            ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          searchOnTestThread,
          searchFactsOnTestThread,
          searchLyricsSourceProvider.overrideWithValue(const FixedSearchLyrics([])),
        ],
        child: MaterialApp(
          theme: buildAppTheme(AppThemeChoice.system, Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: AppShell(
            miniPlayer: const SizedBox(width: double.infinity, height: 64),
            tabRouteBuilder: routes,
          ),
        ),
      ),
    );
    Future<void> settleSearch() async {
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    final container = ProviderScope.containerOf(tester.element(find.byType(AppShell)));
    container
        .read(tabNavigatorKeysProvider)[MainTab.home]!
        .currentState!
        .pushNamed(ShellRoutes.search);
    await settleSearch();
    _setKeyboard(tester, 300);
    await tester.enterText(find.byType(TextField), 'lantern');
    await settleSearch();
    expect(find.byType(SearchResultTile), findsWidgets);

    final rebuiltPerFrame = <List<String>>[];
    debugOnRebuildDirtyWidget = (element, _) =>
        rebuiltPerFrame.last.add(element.widget.runtimeType.toString());
    addTearDown(() => debugOnRebuildDirtyWidget = null);
    // Closes from 300 dp, ending with small steps through the system bar.
    for (final double height in [270, 230, 180, 130, 90, 60, 44, 34, 24, 14, 6, 0]) {
      rebuiltPerFrame.add([]);
      _setKeyboard(tester, height);
      await tester.pump(const Duration(milliseconds: 16));
    }
    debugOnRebuildDirtyWidget = null;

    int framesRebuilding(Type type) =>
        rebuiltPerFrame.where((frame) => frame.contains(type.toString())).length;
    expect(framesRebuilding(AppShell), 0);
    expect(framesRebuilding(SearchResultTile), 0);
    // The pages follow the bottom padding once: when the keyboard stops covering the mini player
    // and the bottom bar, the list's end moves from above the keyboard to above the bars.
    expect(framesRebuilding(TabPageScaffold), 1);
  });
}
