import '../../core/l10n/app_localizations.dart';

/// The three tabs of the bottom bar, in order.
enum MainTab {
  home,
  library,
  playlists;

  String label(AppLocalizations l10n) => switch (this) {
    home => l10n.navHome,
    library => l10n.navLibrary,
    playlists => l10n.navPlaylists,
  };
}
