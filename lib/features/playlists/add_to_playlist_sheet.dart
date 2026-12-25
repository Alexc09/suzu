import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/action_rows.dart';
import '../../core/widgets/option_rows.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/save_or_tell.dart';
import '../../core/widgets/undo_snackbar.dart';
import 'add_to_playlist_rows.dart';
import 'add_to_playlist_view_model.dart';
import 'add_to_playlist_words.dart';
import 'add_to_playlist_writer.dart';
import 'playlist_name_sheet.dart';
import 'playlist_widgets.dart';

/// [showAddSongsToPlaylistSheet] for one song.
Future<bool> showAddToPlaylistSheet(
  BuildContext context, {
  required int songId,
  required String songTitle,
}) => showAddSongsToPlaylistSheet(context, songIds: [songId], songTitles: [songTitle]);

/// Opens "Add to playlist" (design tonal-export.js `openAdd`) from the player, a song's menu or
/// selected songs. [songTitles] are the titles of [songIds] in the same order. The message shows on
/// [context]'s page. True when songs were added; false when they were only taken out, or when the
/// sheet, or the New playlist sheet after it, was closed (review R3-B01).
Future<bool> showAddSongsToPlaylistSheet(
  BuildContext context, {
  required List<int> songIds,
  required List<String> songTitles,
}) async {
  assert(songIds.length == songTitles.length, 'one title per song');
  if (songIds.isEmpty) return false;
  final isAdded = await showAppBottomSheet<Future<bool>>(
    context: context,
    builder: (_) => AddToPlaylistSheet(
      songIds: List.unmodifiable(songIds),
      songTitles: List.unmodifiable(songTitles),
      pageContext: context,
    ),
  );
  return await isAdded ?? false;
}

/// Tick as many lists as you like; nothing is saved until the button. One song can also be taken
/// out of a list; several songs are only added.
class AddToPlaylistSheet extends ConsumerWidget {
  const AddToPlaylistSheet({
    super.key,
    required this.songIds,
    required this.songTitles,
    required this.pageContext,
  });

  final List<int> songIds;
  final List<String> songTitles;
  final BuildContext pageContext;

  bool get _isOneSong => songIds.length == 1;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final provider = addToPlaylistViewModelProvider(PickedSongs(songIds));
    final state = ref.watch(provider);
    final hasChanges = state.addTo.isNotEmpty || state.takeOutOf.isNotEmpty;
    return BottomSheetFrame(
      title: _isOneSong ? l10n.playlistsAddTitle : l10n.addManyTitle(songIds.length),
      subtitle: addToPlaylistSubtitle(l10n, songTitles),
      footer: SheetActions(
        children: [
          _SaveButton(
            label: addToPlaylistButton(l10n, state),
            onPressed: hasChanges ? () => _saveTicks(context, ref, state) : null,
          ),
        ],
      ),
      child: state.isLoading
          ? Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Center(child: CircularProgressIndicator(semanticsLabel: l10n.loading)),
            )
          : state.loadError != null
          ? LoadFailedState(onRetry: () => ref.invalidate(provider))
          : _lists(context, ref, state, ref.read(provider.notifier)),
    );
  }

  Widget _lists(
    BuildContext context,
    WidgetRef ref,
    AddToPlaylistState state,
    AddToPlaylistViewModel viewModel,
  ) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // An action, above the playlists so it never scrolls away (design 2026-12-21).
        ActionRows(
          isInSheet: true,
          top: AppSpacing.xs,
          bottom: AppSpacing.sm,
          children: [
            ActionRowButton(
              icon: AppIcons.add,
              title: l10n.playlistsNew,
              subtitle: _isOneSong ? l10n.playlistsAddNewHint : l10n.addManyNewHint(songIds.length),
              onTap: () => _saveWithNewPlaylist(context, ref, state, viewModel),
            ),
          ],
        ),
        OptionList(
          bottom: 0,
          children: [
            AddToPlaylistRow(
              target: null,
              name: l10n.playlistsFavourites,
              songCount: state.favouriteCount,
              state: state,
              onToggle: viewModel.toggle,
            ),
            for (final playlist in state.playlists)
              AddToPlaylistRow(
                key: ValueKey(playlist.id),
                target: playlist.id,
                name: playlist.name,
                songCount: playlist.songCount,
                state: state,
                onToggle: viewModel.toggle,
              ),
          ],
        ),
      ],
    );
  }

  void _saveTicks(BuildContext context, WidgetRef ref, AddToPlaylistState state) {
    final save = _saver(ref, state);
    final isSaved = save();
    Navigator.of(context).pop(isSaved.then((isSaved) => isSaved && state.addTo.isNotEmpty));
  }

  /// New playlist: after its name, the songs go in, and the ticks made before are saved too.
  Future<void> _saveWithNewPlaylist(
    BuildContext context,
    WidgetRef ref,
    AddToPlaylistState state,
    AddToPlaylistViewModel viewModel,
  ) async {
    final l10n = AppLocalizations.of(context);
    final save = _saver(ref, state);
    final suggested = viewModel.suggestName(l10n.playlistsNew, l10n.playlistsNewNumbered);
    // The caller learns whether a playlist was made only once it is saved.
    final isCreated = Completer<bool>();
    Navigator.of(context).pop(isCreated.future);
    if (!pageContext.mounted) return isCreated.complete(false);
    var isSaved = false;
    try {
      final name = await showPlaylistNameSheet(
        pageContext,
        title: l10n.playlistsNameNewTitle,
        subtitle: _isOneSong
            ? l10n.playlistsNameWithSongSubtitle(songTitles.single)
            : l10n.addManyNameSubtitle(songIds.length),
        initialName: suggested,
        confirmLabel: l10n.playlistsCreate,
      );
      if (name != null) isSaved = await save(newPlaylistName: name);
    } finally {
      // Always answers, so the caller never waits for ever.
      isCreated.complete(isSaved);
    }
  }

  /// Saves the ticks of [state] and says so, with Undo, or that it failed; true when saved. It takes what it needs now, because the
  /// sheet, and in selection mode the bar that opened it, are gone by then.
  Future<bool> Function({String? newPlaylistName}) _saver(WidgetRef ref, AddToPlaylistState state) {
    final writer = ref.read(addToPlaylistWriterProvider);
    final messenger = ScaffoldMessenger.of(pageContext);
    final l10n = AppLocalizations.of(pageContext);
    return ({newPlaylistName}) async {
      final changes = PlaylistChanges(
        songIds: songIds,
        addTo: state.addTo,
        takeOutOf: state.takeOutOf,
        newPlaylistName: newPlaylistName,
      );
      final saved = await saveOrTellOn(messenger, () => writer.save(changes));
      if (saved == null) return false;
      if (!messenger.mounted) return true;
      showAppSnackBarOn(
        messenger,
        message: addToPlaylistMessage(l10n, changes, state),
        onUndo: () => writer.undo(saved),
      );
      return true;
    };
  }
}

/// Off, it keeps its colour at half strength (design `.flt-foot .pill-btn[disabled]`).
class _SaveButton extends StatelessWidget {
  const _SaveButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  static const double _offOpacity = 0.5;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Opacity(
      opacity: onPressed == null ? _offOpacity : 1,
      child: FilledButtonTheme(
        data: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            disabledBackgroundColor: colors.primary,
            disabledForegroundColor: colors.onPrimary,
          ).merge(FilledButtonTheme.of(context).style),
        ),
        child: PillButton(label: label, onPressed: onPressed),
      ),
    );
  }
}
