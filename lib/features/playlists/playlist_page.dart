import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/logic/song_sort.dart';
import '../../data/queries/library_song.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/l10n/word_in_sentence.dart';
import '../../core/theme/app_icons.dart';
import '../../core/widgets/app_menu.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/list_skeleton.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/save_or_tell.dart';
import '../../core/widgets/tab_page_scaffold.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../core/delete/in_list_undo.dart';
import '../../core/navigation/page_leave_listener.dart';
import '../../core/selection/song_selection.dart';
import '../../shared/song_lists/sort_sheet.dart';
import 'order/playlist_order.dart';
import 'playlist_hero.dart';
import 'playlist_count.dart';
import 'playlist_editor.dart';
import 'playlist_menu.dart';
import 'playlist_songs.dart';
import 'playlist_view_model.dart';
import 'playlist_widgets.dart';
import 'playlists_actions.dart';
import 'remove_from_playlist.dart';
import 'shown_songs.dart';
import '../../core/shuffle/list_source.dart';

/// A user playlist: its covers and name (design "Backdrop"), its songs with Sort and
/// Filter, and dragging songs into another order. Its own menu is the top bar's ⋮.
class PlaylistPage extends ConsumerStatefulWidget {
  const PlaylistPage({super.key, required this.playlistId});

  final int playlistId;

  @override
  ConsumerState<PlaylistPage> createState() => _PlaylistPageState();
}

class _PlaylistPageState extends ConsumerState<PlaylistPage> {
  NotifierProvider<PlaylistViewModel, PlaylistState> get _provider =>
      playlistViewModelProvider(widget.playlistId);

  NotifierProvider<PlaylistOrderNotifier, PlaylistOrder> get _order =>
      playlistOrderProvider(widget.playlistId);

  PlaylistKey get _playlist => (isSmart: false, id: widget.playlistId);

  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: () => ref.read(_order.notifier).saveForNow());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(_provider);
    final isOrdering = ref.watch(_order.select((order) => order.isOn));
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
    VoidCallback? shuffle({bool withOptions = false}) => shuffleSongs == null || songIds.isEmpty
        ? null
        : () {
            _finishOrder();
            shuffleAction(
              context,
              shuffleSongs,
              songIds,
              listName: state.name,
              source: ListSource.playlist,
              listId: widget.playlistId,
              withOptions: withOptions,
            )!();
          };
    final page = TabPageScaffold(
      title: state.name,
      done: isOrdering ? (label: l10n.playlistsDone, onPressed: _finishOrder) : null,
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
        onPlay: songIds.isEmpty
            ? null
            : () {
                _finishOrder();
                _play(songIds);
              },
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
        else
          PlaylistSongsSliver(
            playlist: _playlist,
            listKey: playlistListKey(widget.playlistId),
            shown: shown,
            onPlay: (index) => _play(songIds, startIndex: index),
            onRemove: (entry) => _remove(shown.placeInPlaylist(entry), entry.song),
            onHold: _startByHold,
            beforeSortOrFilter: _finishOrder,
          ),
      ],
    );
    return PopScope(
      canPop: !isOrdering,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _finishOrder();
      },
      child: PageLeaveListener(onLeave: _finishOrder, child: page),
    );
  }

  void _play(List<int> songIds, {int startIndex = 0}) => ref
      .read(playlistsActionsProvider)
      .onPlaySongs(
        songIds,
        startIndex: startIndex,
        listName: ref.read(_provider).name,
        source: ListSource.playlist,
        listId: widget.playlistId,
      );

  /// Songs move only in the user's own order, with every song on the page.
  void _useMyOrder() {
    ref.read(playlistSortProvider(_playlist).notifier).pick(const SongSortChoice.myOrder());
    ref.read(playlistFilterProvider(_playlist).notifier).clear();
  }

  void _reorder() {
    _useMyOrder();
    _startOrder();
  }

  /// A song was held. With another sort or a filter on, says so instead.
  bool _startByHold() {
    final l10n = AppLocalizations.of(context);
    final sort = ref.read(playlistSortProvider(_playlist)).key;
    final isFiltered = ref.read(shownSongsProvider(_playlist)).value?.isFilterActive ?? false;
    if (sort == SongSortKey.myOrder && !isFiltered) {
      _startOrder();
      return true;
    }
    showAppSnackBar(
      context,
      message: sort == SongSortKey.myOrder
          ? l10n.playlistsFilterIsOn
          : l10n.playlistsSortedBy(wordInSentence(l10n, sort.label(l10n))),
      action: (
        label: l10n.playlistsUseMyOrder,
        onPressed: () {
          if (mounted) _useMyOrder();
        },
      ),
    );
    return false;
  }

  void _startOrder() {
    final l10n = AppLocalizations.of(context);
    final state = ref.read(_provider);
    if (ref.read(songSelectionProvider).isActive) ref.read(songSelectionProvider.notifier).exit();
    // Its strip lies between the songs.
    ref.read(inListUndoProvider.notifier).hide();
    ref.read(_order.notifier).start();
    SemanticsService.sendAnnouncement(
      View.of(context),
      l10n.playlistsDragMode(l10n.songCount(state.songs.length), state.name),
      Directionality.of(context),
    );
  }

  /// Done, Back, leaving the page and the page's own buttons: saves the order, if songs were
  /// moved. The message goes through the navigator, which stays when the page closes.
  Future<void> _finishOrder() async {
    if (!ref.read(_order).isOn) return;
    final hostContext = Navigator.of(context).context;
    final name = ref.read(_provider).name;
    final AsyncCallback? undo;
    try {
      undo = await ref.read(_order.notifier).finish();
    } on Exception catch (error) {
      debugPrint('Could not save the order of a playlist: $error');
      if (!hostContext.mounted) return;
      showAppSnackBar(
        hostContext,
        message: AppLocalizations.of(hostContext).ownProgressionFailed(name),
      );
      return;
    }
    if (undo == null || !hostContext.mounted) return;
    showAppSnackBar(
      hostContext,
      message: AppLocalizations.of(hostContext).playlistsOrderSaved,
      onUndo: undo,
    );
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
    // The message and its Undo outlive the page.
    final hostContext = Navigator.of(context).context;
    final editor = ref.read(playlistEditorProvider);
    final viewModel = ref.read(_provider.notifier);
    final removed = await saveOrTell(hostContext, () => viewModel.removeAt(index));
    if (removed == null || !hostContext.mounted) return;
    showAppSnackBar(
      hostContext,
      message: l10n.playlistsRemoved(song.title),
      onUndo: () => editor.restore(removed),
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
