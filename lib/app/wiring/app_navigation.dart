import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../shell/main_tab.dart';

/// The app's root navigator: Now playing and the Queue open on it, above the tabs (spec §3).
/// Its context also shows snackbars for actions that come without a context.
final rootNavigatorKeyProvider = Provider<GlobalKey<NavigatorState>>(
  (ref) => GlobalKey<NavigatorState>(debugLabel: 'root'),
);

/// The main tab that shows; seams such as Playlists › "Go to your songs" switch it.
final currentTabProvider = NotifierProvider<CurrentTab, MainTab>(
  CurrentTab.new,
);

/// The navigator of each main tab, which holds the pages opened in it.
final tabNavigatorKeysProvider = Provider<Map<MainTab, GlobalKey<NavigatorState>>>(
  (ref) => {
    for (final tab in MainTab.values) tab: GlobalKey<NavigatorState>(debugLabel: 'tab ${tab.name}'),
  },
);

/// The tab shown at start (Settings › Playback › "Open the app on"); main.dart reads it.
final initialTabProvider = Provider<MainTab>((ref) => MainTab.home);

class CurrentTab extends Notifier<MainTab> {
  @override
  MainTab build() => ref.read(initialTabProvider);

  void select(MainTab tab) => state = tab;
}

/// The wording for code with no widget context (list names for "Playing from").
AppLocalizations appL10nOf(GlobalKey<NavigatorState> key) {
  final context = key.currentContext;
  if (context == null) {
    throw StateError('The app wording is used before the app is shown.');
  }
  return AppLocalizations.of(context);
}

/// Shows the app snackbar from the root navigator; does nothing before the app is shown.
void showRootSnackBar(
  GlobalKey<NavigatorState> key, {
  required String message,
  VoidCallback? onUndo,
}) {
  final context = key.currentContext;
  if (context == null) return; // The app is not on screen yet: nobody to tell.
  showAppSnackBar(context, message: message, onUndo: onUndo);
}
