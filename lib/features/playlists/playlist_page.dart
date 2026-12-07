import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/logic/song_sort.dart';
import '../../data/queries/library_song.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_icons.dart';
import '../../core/widgets/app_menu.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/list_skeleton.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/tab_page_scaffold.dart';
import '../../core/widgets/undo_snackbar.dart';
import 'playlist_edit_row.dart';
import 'playlist_hero.dart';
import 'playlist_count.dart';
import 'playlist_menu.dart';
import 'playlist_songs.dart';
import 'playlist_view_model.dart';
import 'playlist_widgets.dart';
import 'playlists_actions.dart';
import 'remove_from_playlist.dart';
import 'shown_songs.dart';
import '../../core/shuffle/list_source.dart';

/// A user playlist: its covers and name (design "Backdrop"), its songs with Sort and
/// Filter, and Reorder with ↑, ↓ and
/// remove. Its own menu is the top bar's ⋮.
class PlaylistPage extends ConsumerStatefulWidget {
  const PlaylistPage({super.key, required this.playlistId});

  final int playlistId;

  @override
  ConsumerState<PlaylistPage> createState() => _PlaylistPageState();
}

class _PlaylistPageState extends ConsumerState<PlaylistPage> {
  NotifierProvider<PlaylistViewModel, PlaylistState> get _provider =>
      playlistViewModelProvider(widget.playlistId);

  PlaylistKey get _playlist => (isSmart: false, id: widget.playlistId);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(_provider);
    final viewModel = ref.read(_provider.notifier);
    ref.listen(_provider.select((s) => s.isGone), (_, isGone) {
      // Deleted somewhere else while open: leave the page.
      if (isGone && (ModalRoute.of(context)?.isCurrent ?? false)) {
        Navigator.of(context).pop();
      }
    });

    final shown = ref.watch(shownSongsProvider(_playlist)).value;
    final isShown = !state.isLoading && state.loadError == null && shown != null;
    final songs = isShown ? state.songs : const <LibrarySong>[];
    final songIds = shown?.songIds ?? const [];
    final shuffleSongs = ref.watch(playlistsActionsProvider).onShuffleSongs;
    VoidCallback? shuffle({bool withOptions = false}) => shuffleAction(
      context,
      shuffleSongs,
      songIds,
      listName: state.name,
      source: ListSource.playlist,
      withOptions: withOptions,
    );
    return TabPageScaffold(
      title: state.name,
      menuEntries: isShown ? _menuEntries(songIds, shuffle(withOptions: true)) : const [],
      hero: playlistHero(
        context,
        name: state.name,
        count: !isShown
            ? ''
            : songs.isEmpty
            ? l10n.playlistsRowSongs(0)
            : playlistCountText(l10n, total: songs.length, shown: shown),
        songs: songs,
        emptyIcon: AppIcons.queueMusic,
        onPlay: songIds.isEmpty ? null : () => _play(songIds),
        hasShuffle: shuffleSongs != null,
        onShuffle: shuffle(),
        onShuffleOptions: shuffle(withOptions: true),
      ),
      slivers: [
        if (state.loadError != null)
          SliverToBoxAdapter(child: LoadFailedState(onRetry: () => ref.invalidate(_provider)))
        else if (!isShown)
          const SliverToBoxAdapter(child: ListSkeleton())
        else if (state.songs.isEmpty)
          const SliverToBoxAdapter(child: _EmptyPlaylist())
        else ...[
          if (state.isEditing)
            SliverToBoxAdapter(
              child: SongListHeader(
                label: l10n.playlistsMoveOrRemove,
                buttonLabel: l10n.playlistsDone,
                buttonIcon: AppIcons.done,
                onButton: () => viewModel.setEditing(false),
              ),
            ),
          if (state.isEditing)
            SliverList.builder(
              itemCount: state.songs.length,
              itemBuilder: (context, index) => PlaylistEditRow(
                song: state.songs[index],
                isFirst: index == 0,
                isLast: index == state.songs.length - 1,
                onUp: () => viewModel.moveUp(index),
                onDown: () => viewModel.moveDown(index),
                onRemove: () => _remove(index, state.songs[index]),
              ),
            )
          else
            PlaylistSongsSliver(
              playlist: _playlist,
              listKey: playlistListKey(widget.playlistId),
              shown: shown,
              onPlay: (index) => _play(songIds, startIndex: index),
              onRemove: (entry) => _remove(shown.placeInPlaylist(entry), entry.song),
            ),
        ],
      ],
    );
  }

  void _play(List<int> songIds, {int startIndex = 0}) => ref
      .read(playlistsActionsProvider)
      .onPlaySongs(
        songIds,
        startIndex: startIndex,
        listName: ref.read(_provider).name,
        source: ListSource.playlist,
      );

  /// Songs move only in the user's own order, with every song on the page.
  void _reorder() {
    ref.read(playlistSortProvider(_playlist).notifier).pick(const SongSortChoice.myOrder());
    ref.read(playlistFilterProvider(_playlist).notifier).clear();
    ref.read(_provider.notifier).setEditing(true);
  }

  List<AppMenuItem> _menuEntries(List<int> shownSongIds, VoidCallback? shuffleOptions) {
    final l10n = AppLocalizations.of(context);
    final state = ref.read(_provider);
    final songCount = state.songs.length;
    return playlistMenuEntries(
      context,
      ref,
      playlistId: widget.playlistId,
      name: state.name,
      songCount: songCount,
      hasExport: songCount > 0,
      pageEntries: [
        if (songCount > 1)
          AppMenuItem(icon: AppIcons.swapVert, label: l10n.playlistsReorder, onSelected: _reorder),
        ...songListMenuEntries(
          l10n,
          ref,
          listKey: playlistListKey(widget.playlistId),
          songIds: shownSongIds,
          shuffleOptions: shuffleOptions,
        ),
      ],
    );
  }

  /// Takes out the song at [index] of the whole playlist.
  Future<void> _remove(int index, LibrarySong song) async {
    // The playlist changed while the row's menu was open: that place holds another song now.
    if (ref.read(_provider).songs.elementAtOrNull(index)?.id != song.id) return;
    final l10n = AppLocalizations.of(context);
    final viewModel = ref.read(_provider.notifier);
    final removed = await viewModel.removeAt(index);
    if (!mounted) return;
    showAppSnackBar(
      context,
      message: l10n.playlistsRemoved(song.title),
      onUndo: () => viewModel.undoRemove(removed),
    );
  }
}

/// An empty playlist: "No songs yet" with a small "Go to your songs".
class _EmptyPlaylist extends ConsumerWidget {
  const _EmptyPlaylist();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final goToSongs = ref.watch(playlistsActionsProvider).onGoToSongs;
    return EmptyState(
      icon: AppIcons.queueMusic,
      title: l10n.playlistsEmptyTitle,
      message: l10n.playlistsEmptyText,
      actions: [
        if (goToSongs != null)
          PillButton(
            label: l10n.playlistsGoToSongs,
            icon: AppIcons.libraryMusic,
            style: PillButtonStyle.tonal,
            isSmall: true,
            onPressed: () => goToSongs(context),
          ),
      ],
    );
  }
}
