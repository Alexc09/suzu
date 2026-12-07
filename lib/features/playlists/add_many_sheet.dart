import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:music_player/core/widgets/option_rows.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/undo_snackbar.dart';
import 'add_many_view_model.dart';
import 'add_many_writer.dart';
import 'add_to_playlist_rows.dart';
import 'add_to_playlist_sheet.dart';
import 'playlist_name_sheet.dart';
import 'playlist_widgets.dart';

/// Opens "Add to playlist" for the picked songs (selection mode). [songTitles] are the titles
/// of [songIds] in the same order, for the subtitle. With one song it is the one-song sheet.
/// True when a row was picked or a new playlist was made; false when the sheet, or the New
/// playlist sheet after it, was closed with nothing done (review R3-B01).
Future<bool> showAddSongsToPlaylistSheet(
  BuildContext context, {
  required List<int> songIds,
  required List<String> songTitles,
}) async {
  assert(songIds.length == songTitles.length, 'one title per song');
  if (songIds.isEmpty) return false;
  if (songIds.length == 1) {
    return showAddToPlaylistSheet(context, songId: songIds.first, songTitle: songTitles.first);
  }
  final isDone = await showAppBottomSheet<Future<bool>>(
    context: context,
    builder: (sheetContext) => AddManySheet(
      songIds: List.unmodifiable(songIds),
      songTitles: List.unmodifiable(songTitles),
      pageContext: context,
    ),
  );
  return await isDone ?? false;
}

/// The snackbar text after a tap; null when nothing went in (all were already there).
String addManyMessage(AppLocalizations l10n, AddManyResult result) {
  final added = result.addedCount;
  final name = result.listName;
  if (added == 0) return l10n.addManyAllAlreadyIn(result.total, name);
  if (added == result.total) return l10n.addManyAdded(added, name);
  return l10n.addManyAddedSomeIn(added, name, result.total - added);
}

class AddManySheet extends ConsumerWidget {
  const AddManySheet({
    super.key,
    required this.songIds,
    required this.songTitles,
    required this.pageContext,
  });

  final List<int> songIds;
  final List<String> songTitles;
  final BuildContext pageContext;

  int get _count => songIds.length;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final provider = addManyViewModelProvider(PickedSongs(songIds));
    final state = ref.watch(provider);
    final viewModel = ref.read(provider.notifier);

    return BottomSheetFrame(
      title: l10n.addManyTitle(_count),
      subtitle: _count > 2
          ? l10n.addManyNamesMore(
              addManyShortTitle(songTitles[0]),
              addManyShortTitle(songTitles[1]),
              _count - 2,
            )
          : l10n.addManyNamesTwo(songTitles[0], songTitles[1]),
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
                OptionList(
                  top: AppSpacing.xs,
                  bottom: 0,
                  children: [
                    AddToPlaylistRow(
                      icon: AppIcons.add,
                      title: l10n.playlistsNew,
                      subtitle: l10n.addManyNewHint(_count),
                      onTap: () => _createWithSongs(context, ref, viewModel),
                    ),
                    _AddManyRow(
                      icon: AppIcons.favorite,
                      isIconPrimary: true,
                      title: l10n.playlistsFavourites,
                      songCount: state.favouriteCount,
                      inCount: state.favouritesInCount,
                      total: _count,
                      onTap: () =>
                          _apply(context, ref, viewModel.addToFavourites(l10n.playlistsFavourites)),
                    ),
                    for (final playlist in state.playlists)
                      _AddManyRow(
                        icon: AppIcons.queueMusic,
                        title: playlist.name,
                        songCount: playlist.songCount,
                        inCount: state.inCountOf(playlist.id),
                        total: _count,
                        onTap: () => _apply(context, ref, viewModel.addToPlaylist(playlist)),
                      ),
                  ],
                ),
                AddToPlaylistTip(l10n.addManyTip),
              ],
            ),
    );
  }

  /// Tapping closes the sheet; the snackbar says what happened and offers Undo.
  Future<void> _apply(BuildContext context, WidgetRef ref, Future<AddManyResult> change) async {
    final writer = ref.read(addManyWriterProvider);
    if (context.mounted) Navigator.of(context).pop(Future.value(true));
    final result = await change;
    if (!pageContext.mounted) return;
    _showSnackBar(result, writer);
  }

  void _showSnackBar(AddManyResult result, AddManyWriter writer) {
    showAppSnackBar(
      pageContext,
      message: addManyMessage(AppLocalizations.of(pageContext), result),
      onUndo: result.addedCount == 0 ? null : () => writer.undo(result),
    );
  }

  Future<void> _createWithSongs(
    BuildContext context,
    WidgetRef ref,
    AddManyViewModel viewModel,
  ) async {
    final l10n = AppLocalizations.of(context);
    final writer = ref.read(addManyWriterProvider);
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
        subtitle: l10n.addManyNewHint(_count),
        initialName: suggested,
        confirmLabel: l10n.playlistsCreate,
      );
    } finally {
      // Always answers, so the caller never waits for ever.
      isCreated.complete(name != null);
    }
    if (name == null) return;
    // The sheet's view model closed with the sheet, so the writer makes the playlist.
    final result = await writer.createWithSongs(name, songIds);
    if (!pageContext.mounted) return;
    _showSnackBar(result, writer);
  }
}

/// A list row with a round tick at the end, like the one-song sheet's rows: ticked when all
/// picked songs are in (screen readers hear "checked"), "mixed" when some are.
class _AddManyRow extends StatelessWidget {
  const _AddManyRow({
    required this.icon,
    required this.title,
    required this.songCount,
    required this.inCount,
    required this.total,
    required this.onTap,
    this.isIconPrimary = false,
  });

  final IconData icon;
  final bool isIconPrimary;
  final String title;
  final int songCount;
  final int inCount;
  final int total;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isAllIn = inCount >= total;
    final isSomeIn = inCount > 0 && !isAllIn;
    final songs = l10n.playlistsRowSongs(songCount);
    final subtitle = isAllIn
        ? l10n.libraryJoined(songs, l10n.addManyAllIn(total))
        : isSomeIn
        ? l10n.libraryJoined(songs, l10n.addManySomeIn(inCount, total))
        : songs;
    return AddToPlaylistRow(
      icon: icon,
      isIconPrimary: isIconPrimary,
      title: title,
      subtitle: subtitle,
      tick: isAllIn
          ? AddToPlaylistTick.all
          : isSomeIn
          ? AddToPlaylistTick.some
          : AddToPlaylistTick.none,
      onTap: onTap,
    );
  }
}

/// The longest song title the subtitle names before "…". Two long titles cut by the subtitle's
/// own two-line limit lost "and N more" (design review B06); 24 + 24 characters and the count fit
/// in two lines at 412 dp, also at text size 1.3.
const int addManyTitleMaxChars = 24;

/// [title] cut to [addManyTitleMaxChars] characters with "…" when longer.
String addManyShortTitle(String title) {
  final characters = title.characters;
  if (characters.length <= addManyTitleMaxChars) return title;
  return '${characters.take(addManyTitleMaxChars - 1).toString().trimRight()}…';
}
