import 'package:flutter/material.dart';

import '../core/l10n/app_localizations.dart';
import '../core/navigation/shell_routes.dart';
import '../core/widgets/tab_page_scaffold.dart';
import 'placeholders/placeholder_pages.dart';
import 'shell/main_tab.dart';
import '../features/home/home_page.dart';
import '../features/library/library_page.dart';
import '../features/playlists/playlists_page.dart';
import '../features/search/search_page.dart';
import '../features/settings/settings_page.dart';
import '../features/styles/styles_tab.dart';

/// Builds the routes of one main tab's navigator: its root page, plus the pushed views every tab
/// can open (spec §3). Pushed views use `MaterialPageRoute`; the theme gives them the design's
/// slide-and-fade. Stats is not in milestone 1 and keeps its placeholder.
Route<void> buildTabRoute(
  RouteSettings settings, {
  required MainTab tab,
  required ScrollController rootScrollController,
}) {
  WidgetBuilder builder;
  switch (settings.name) {
    case ShellRoutes.settings:
      builder = (context) => const SettingsPage();
    case ShellRoutes.stats:
      builder = (context) => PushedPlaceholderPage(
        title: AppLocalizations.of(context).pageStats,
        buttons: TopBarButtons.settingsOnly,
      );
    case Navigator.defaultRouteName:
      // The tab root gets the shell's scroll controller so a second tap on its nav item can
      // scroll it to the top.
      builder = (context) => PrimaryScrollController(
        controller: rootScrollController,
        child: switch (tab) {
          MainTab.home => HomePage(scrollController: rootScrollController),
          MainTab.library => const LibraryPage(stylesTab: StylesTabSliver()),
          MainTab.playlists => const PlaylistsPage(),
          MainTab.search => const SearchPage(),
        },
      );
    default:
      throw ArgumentError.value(
        settings.name,
        'settings.name',
        'No page for this route',
      );
  }
  return MaterialPageRoute<void>(settings: settings, builder: builder);
}
