import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/selection/song_selection.dart';
import '../../core/theme/app_icons.dart';
import '../../core/widgets/app_menu.dart';
import '../../core/widgets/save_or_tell.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../data/providers.dart';
import 'add_songs_sheet.dart';
import 'playlist_name_sheet.dart';
import 'playlists_actions.dart';
import 'smart/smart_navigation.dart';
import 'undo_name.dart';

/// A playlist's own menu: Rename, Add songs, [pageEntries], Export, Delete. The Playlists tab
/// opens it by holding a row (without [pageEntries]), the playlist's page with its ⋮.
List<AppMenuItem> playlistMenuEntries(
  BuildContext context,
  WidgetRef ref, {
  required int playlistId,
  required String name,
  required int songCount,
  List<AppMenuItem> pageEntries = const [],
  bool hasExport = true,
}) {
  final l10n = AppLocalizations.of(context);
  final export = ref.read(playlistsActionsProvider).onExportPlaylist;
  return [
    AppMenuItem(
      icon: AppIcons.edit,
      label: l10n.playlistsRename,
      onSelected: () => _rename(context, ref, playlistId, name, songCount),
    ),
    AppMenuItem(
      icon: AppIcons.playlistAdd,
      label: l10n.playlistsAddSongs,
      onSelected: () => showAddSongsSheet(context, playlistId: playlistId, name: name),
    ),
    ...pageEntries,
    if (hasExport && export != null)
      _exportItem(context, name, songCount, () => export(context, playlistId)),
    AppMenuItem(
      icon: AppIcons.delete,
      label: l10n.playlistsDelete,
      onSelected: () => _delete(context, ref, playlistId),
    ),
  ];
}

/// What the pages of both kinds add to the menu: Select songs, and Shuffle options (the page's
/// Shuffle has no ▾).
List<AppMenuItem> songListMenuEntries(
  AppLocalizations l10n,
  WidgetRef ref, {
  required Object listKey,
  required List<int> songIds,
  required VoidCallback? shuffleOptions,
}) => [
  if (songIds.isNotEmpty)
    AppMenuItem(
      icon: AppIcons.checkCircle,
      label: l10n.playlistsSelectSongs,
      onSelected: () => ref.read(songSelectionProvider.notifier).start(listKey, songIds),
    ),
  if (songIds.length > 1 && shuffleOptions != null)
    AppMenuItem(
      icon: AppIcons.shuffle,
      label: l10n.playlistsShuffleOptions,
      onSelected: shuffleOptions,
    ),
];

/// A smart playlist's own menu: Edit rules, Rename, [pageEntries], Export, Delete.
List<AppMenuItem> smartPlaylistMenuEntries(
  BuildContext context,
  WidgetRef ref, {
  required int playlistId,
  required String name,
  required int songCount,
  List<AppMenuItem> pageEntries = const [],
  bool hasExport = true,
}) {
  final l10n = AppLocalizations.of(context);
  final export = ref.read(playlistsActionsProvider).onExportSmartPlaylist;
  return [
    AppMenuItem(
      icon: AppIcons.tune,
      label: l10n.smartEditRules,
      onSelected: () => openSmartBuilder(context, ref, playlistId: playlistId),
    ),
    AppMenuItem(
      icon: AppIcons.edit,
      label: l10n.smartRename,
      onSelected: () => openSmartBuilder(context, ref, playlistId: playlistId, focusName: true),
    ),
    ...pageEntries,
    if (hasExport && export != null)
      _exportItem(context, name, songCount, () => export(context, playlistId)),
    AppMenuItem(
      icon: AppIcons.delete,
      label: l10n.smartDelete,
      onSelected: () => _deleteSmart(context, ref, playlistId),
    ),
  ];
}

AppMenuItem _exportItem(BuildContext context, String name, int songCount, VoidCallback export) {
  final l10n = AppLocalizations.of(context);
  return AppMenuItem(
    icon: AppIcons.fileExport,
    label: l10n.playlistsExport,
    onSelected: songCount > 0
        ? export
        : () => showAppSnackBar(context, message: l10n.playlistsNoSongsIn(name)),
  );
}

/// Renames with Undo. The row or page may be gone by then, so the message goes through the
/// navigator, as in [_delete].
Future<void> _rename(
  BuildContext context,
  WidgetRef ref,
  int playlistId,
  String name,
  int songCount,
) async {
  final l10n = AppLocalizations.of(context);
  final hostContext = Navigator.of(context).context;
  final repository = ref.read(playlistRepositoryProvider);
  final newName = await showPlaylistNameSheet(
    context,
    title: l10n.playlistsNameRenameTitle,
    subtitle: l10n.playlistsRowSongs(songCount),
    initialName: name,
    confirmLabel: l10n.playlistsRename,
    renamingPlaylistId: playlistId,
  );
  if (newName == null || newName == name) return;
  if (!hostContext.mounted) return;
  final isSaved = await saveOrTell(hostContext, () async {
    await repository.rename(playlistId, newName);
    return true;
  });
  if (isSaved == null || !hostContext.mounted) return;
  showAppSnackBar(
    hostContext,
    message: AppLocalizations.of(hostContext).playlistsRenamed(newName),
    onUndo: () => undoUnlessNameTaken(
      hostContext,
      name,
      () => repository.undoRename(playlistId, oldName: name, newName: newName),
    ),
  );
}

/// Deletes at once, with Undo. The playlist's row or page is gone by then, so the message goes
/// through the navigator, which stays.
Future<void> _delete(BuildContext context, WidgetRef ref, int playlistId) async {
  final hostContext = Navigator.of(context).context;
  final repository = ref.read(playlistRepositoryProvider);
  final saved = await saveOrTell(
    hostContext,
    () async => (deleted: await repository.delete(playlistId)),
  );
  final deleted = saved?.deleted;
  if (deleted == null || !hostContext.mounted) return;
  showAppSnackBar(
    hostContext,
    message: AppLocalizations.of(hostContext).playlistsDeleted(deleted.playlist.name),
    onUndo: () => repository.restore(deleted),
  );
}

Future<void> _deleteSmart(BuildContext context, WidgetRef ref, int playlistId) async {
  final hostContext = Navigator.of(context).context;
  final repository = ref.read(smartPlaylistRepositoryProvider);
  final saved = await saveOrTell(
    hostContext,
    () async => (deleted: await repository.delete(playlistId)),
  );
  final deleted = saved?.deleted;
  if (deleted == null || !hostContext.mounted) return;
  showSmartDeletedSnackBar(hostContext, repository, deleted);
}
