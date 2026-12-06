import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../data/providers.dart';
import 'add_to_playlist_view_model.dart';
import 'playlist_editor.dart';
import 'playlist_name_sheet.dart';
import 'playlist_widgets.dart';

/// Opens "Add to playlist" for one song (spec §4.29). Any feature's song menu can reach it
/// through the app's wiring; [context] is where the snackbar shows. True when a row was
/// picked or a new playlist was made; false when the sheet, or the New playlist sheet after it,
/// was closed (Back, scrim, drag) with nothing done (review R3-B01).
Future<bool> showAddToPlaylistSheet(
  BuildContext context, {
  required int songId,
  required String songTitle,
}) async {
  final isDone = await showAppBottomSheet<Future<bool>>(
    context: context,
    builder: (sheetContext) =>
        AddToPlaylistSheet(songId: songId, songTitle: songTitle, pageContext: context),
  );
  return await isDone ?? false;
}

class AddToPlaylistSheet extends ConsumerWidget {
  const AddToPlaylistSheet({
    super.key,
    required this.songId,
    required this.songTitle,
    required this.pageContext,
  });

  final int songId;
  final String songTitle;
  final BuildContext pageContext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final provider = addToPlaylistViewModelProvider(songId);
    final state = ref.watch(provider);
    final viewModel = ref.read(provider.notifier);

    return BottomSheetFrame(
      title: l10n.playlistsAddTitle,
      subtitle: songTitle,
      child: state.isLoading
          ? Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Center(child: CircularProgressIndicator(semanticsLabel: l10n.loading)),
            )
          : state.loadError != null
          ? LoadFailedState(onRetry: () => ref.invalidate(provider))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                  leading: const IconTile(icon: AppIcons.add),
                  title: Text(l10n.playlistsNew),
                  subtitle: Text(l10n.playlistsAddNewHint),
                  onTap: () => _createWithSong(context, ref, viewModel),
                ),
                _CheckRow(
                  isChecked: state.isFavourite,
                  title: l10n.playlistsFavourites,
                  subtitle: state.isFavourite
                      ? l10n.playlistsCountAlreadyIn(state.favouriteCount)
                      : l10n.playlistsRowSongs(state.favouriteCount),
                  onTap: () =>
                      _apply(context, ref, viewModel.toggleFavourite(l10n.playlistsFavourites)),
                ),
                for (final playlist in state.playlists)
                  _CheckRow(
                    isChecked: state.holdingIds.contains(playlist.id),
                    title: playlist.name,
                    subtitle: state.holdingIds.contains(playlist.id)
                        ? l10n.playlistsCountAlreadyIn(playlist.songCount)
                        : l10n.playlistsRowSongs(playlist.songCount),
                    onTap: () => _apply(context, ref, viewModel.togglePlaylist(playlist)),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.md,
                    AppSpacing.xl,
                    0,
                  ),
                  child: Text(
                    l10n.playlistsTapAgain,
                    style: context.appText.note.copyWith(color: context.colors.onSurfaceVariant),
                  ),
                ),
              ],
            ),
    );
  }

  /// Tapping closes the sheet; the snackbar says what happened and offers Undo.
  Future<void> _apply(BuildContext context, WidgetRef ref, Future<PlaylistToggle> change) async {
    final editor = ref.read(playlistEditorProvider);
    final favourites = ref.read(favouritesRepositoryProvider);
    if (context.mounted) Navigator.of(context).pop(Future.value(true));
    final toggle = await change;
    if (!pageContext.mounted) return;
    _showToggleSnackBar(toggle, editor, favourites.addFavourite, favourites.removeFavourite);
  }

  void _showToggleSnackBar(
    PlaylistToggle toggle,
    PlaylistEditor editor,
    Future<void> Function(int songId) addFavourite,
    Future<void> Function(int songId) removeFavourite,
  ) {
    final l10n = AppLocalizations.of(pageContext);
    final isAdded = toggle is AddedToPlaylist || toggle is AddedToFavourites;
    showAppSnackBar(
      pageContext,
      message: isAdded
          ? l10n.playlistsAddedTo(toggle.playlistName)
          : l10n.playlistsRemovedFrom(toggle.playlistName),
      onUndo: () => undoPlaylistToggle(
        toggle,
        songId: songId,
        editor: editor,
        addFavourite: () => addFavourite(songId),
        removeFavourite: () => removeFavourite(songId),
      ),
    );
  }

  Future<void> _createWithSong(
    BuildContext context,
    WidgetRef ref,
    AddToPlaylistViewModel viewModel,
  ) async {
    final l10n = AppLocalizations.of(context);
    final editor = ref.read(playlistEditorProvider);
    final favourites = ref.read(favouritesRepositoryProvider);
    final suggested = viewModel.suggestName(l10n.playlistsNew, l10n.playlistsNewNumbered);
    // The caller learns whether a playlist was made only once the New playlist sheet closes.
    final isCreated = Completer<bool>();
    Navigator.of(context).pop(isCreated.future);
    if (!pageContext.mounted) return isCreated.complete(false);
    String? name;
    try {
      name = await showPlaylistNameSheet(
        pageContext,
        title: l10n.playlistsNameNewTitle,
        subtitle: l10n.playlistsNameWithSongSubtitle(songTitle),
        initialName: suggested,
        confirmLabel: l10n.playlistsCreate,
      );
    } finally {
      // Always answers, so the caller never waits for ever.
      isCreated.complete(name != null);
    }
    if (name == null) return;
    // The sheet's view model closed with the sheet, so the editor makes the playlist.
    final id = await editor.createWithSong(name, songId);
    if (!pageContext.mounted) return;
    _showToggleSnackBar(
      AddedToPlaylist(name, id),
      editor,
      favourites.addFavourite,
      favourites.removeFavourite,
    );
  }
}

/// A row with a rounded checkbox on the left (spec §2 "Checkbox row").
class _CheckRow extends StatelessWidget {
  const _CheckRow({
    required this.isChecked,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final bool isChecked;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => CheckboxListTile(
    value: isChecked,
    onChanged: (_) => onTap(),
    controlAffinity: ListTileControlAffinity.leading,
    contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
    checkboxShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    title: Text(title),
    subtitle: Text(subtitle),
  );
}
