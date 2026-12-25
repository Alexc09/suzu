import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/widgets/save_or_tell.dart';
import '../../../core/widgets/undo_snackbar.dart';
import '../../../data/playlist_import/playlist_import_result.dart';
import '../playlist_name_sheet.dart';
import 'playlist_file_picker.dart';
import 'playlist_import_sheet.dart';
import 'playlist_import_view_model.dart';

/// Playlists ⋮ › Import playlist: Android's file picker, the import, then the result sheet and
/// what its buttons lead to. [openPlaylist] pushes the new playlist's page.
/// [again] is the file of an import that failed ("Try again"); without one the picker opens.
Future<void> importPlaylist(
  BuildContext context,
  WidgetRef ref, {
  required void Function(int playlistId) openPlaylist,
  PickedPlaylistFile? again,
}) async {
  final l10n = AppLocalizations.of(context);
  final viewModel = ref.read(playlistImportViewModelProvider.notifier);
  final outcome = await viewModel.pickAndImport((
    numberedName: l10n.playlistImportNumberedName,
    fallbackName: l10n.playlistImportFallbackName,
    favouritesName: l10n.playlistsFavourites,
  ), again: again);
  if (!context.mounted) return;
  if (outcome.hasFailed) {
    showAppSnackBar(
      context,
      message: l10n.playlistImportFailed,
      action: (
        label: l10n.playlistImportTryAgain,
        onPressed: () {
          if (!context.mounted) return;
          importPlaylist(context, ref, openPlaylist: openPlaylist, again: outcome.failedFile);
        },
      ),
    );
    return;
  }
  final result = outcome.result;
  if (result == null) return;
  final action = await showPlaylistImportSheet(context, result);
  if (!context.mounted || result is! PlaylistImportDone) return;
  switch (action) {
    case PlaylistImportSheetAction.openPlaylist:
      openPlaylist(result.playlistId);
    case PlaylistImportSheetAction.rename:
      final name = await showPlaylistNameSheet(
        context,
        title: l10n.playlistsNameRenameTitle,
        subtitle: l10n.playlistsRowSongs(result.songCount),
        initialName: result.playlistName,
        confirmLabel: l10n.playlistsRename,
        renamingPlaylistId: result.playlistId,
      );
      if (name == null || !context.mounted) return;
      await saveOrTell(context, () async {
        await viewModel.rename(result.playlistId, name);
        return true;
      });
    case PlaylistImportSheetAction.done || null:
      break;
  }
}
