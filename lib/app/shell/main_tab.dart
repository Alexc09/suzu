import 'package:flutter/widgets.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_icons.dart';
import '../../core/widgets/app_bottom_nav.dart';

/// The four bottom-navigation tabs, in order (spec §3).
enum MainTab {
  home(AppIcons.home),
  library(AppIcons.libraryMusic),
  playlists(AppIcons.queueMusic),
  search(AppIcons.search);

  const MainTab(this.icon);

  final IconData icon;

  String label(AppLocalizations l10n) => switch (this) {
    home => l10n.navHome,
    library => l10n.navLibrary,
    playlists => l10n.navPlaylists,
    search => l10n.navSearch,
  };

  AppNavItem navItem(AppLocalizations l10n) =>
      AppNavItem(icon: icon, label: label(l10n));
}
