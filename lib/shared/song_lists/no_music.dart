import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_icons.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/list_skeleton.dart';
import '../../core/widgets/pill_button.dart';
import '../../data/settings/settings_providers.dart';

/// What the buttons of [NoMusicState] do. The app fills it in: the scan and the Music folders page
/// are a feature of their own.
class NoMusicActions {
  const NoMusicActions({required this.chooseMusicFolder, required this.scanAgain});

  /// Opens Settings › Music folders.
  final void Function(BuildContext context) chooseMusicFolder;

  /// Looks for songs again and says what came out of it.
  final Future<void> Function(BuildContext context) scanAgain;
}

/// Fails loudly until the app wires the real actions.
final noMusicActionsProvider = Provider<NoMusicActions>(
  (ref) => throw StateError('noMusicActionsProvider is not wired: override it in lib/app.'),
);

/// The library has no songs yet, but the app still looks for them for the first time, or found some
/// that the pages have not read yet. The app fills it in.
final isMusicStillLoadingProvider = Provider<bool>((ref) => false);

/// A library without any song: the same words and buttons on Home and on every Library tab.
class NoMusicState extends ConsumerWidget {
  const NoMusicState({super.key});

  /// Design: 96 above the icon on an empty library.
  static const EdgeInsets _padding = EdgeInsets.fromLTRB(32, 96, 32, 48);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(isMusicStillLoadingProvider)) return const ListSkeleton();
    final l10n = AppLocalizations.of(context);
    final looksInDefaults = ref.watch(looksOnlyInMusicAndDownloadProvider).value ?? true;
    return EmptyState(
      padding: _padding,
      icon: AppIcons.libraryMusic,
      title: l10n.homeNoMusicTitle,
      message: looksInDefaults ? l10n.homeNoMusicMessage : l10n.musicPlacesNoSongs,
      actions: [
        PillButton(
          label: l10n.homeChooseFolder,
          icon: AppIcons.folder,
          onPressed: () => ref.read(noMusicActionsProvider).chooseMusicFolder(context),
        ),
        PillButton(
          label: l10n.homeScanAgain,
          style: PillButtonStyle.outline,
          onPressed: () => ref.read(noMusicActionsProvider).scanAgain(context),
        ),
      ],
    );
  }
}
