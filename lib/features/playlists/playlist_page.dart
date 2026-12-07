import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/queries/library_song.dart';

import '../../core/delete/in_list_undo.dart';
import '../../core/format/artist_name.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/selection/selectable_song_list.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_menu.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/list_skeleton.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/song_cover.dart';
import '../../core/widgets/tab_page_scaffold.dart';
import '../../core/widgets/undo_snackbar.dart';
import 'playlist_hero.dart';
import 'playlist_length.dart';
import 'playlist_menu.dart';
import 'playlist_view_model.dart';
import 'playlist_widgets.dart';
import 'playlists_actions.dart';
import 'remove_from_playlist.dart';
import '../../core/shuffle/list_source.dart';

/// A user playlist: its covers and name (design "Backdrop"), its songs, and Reorder with ↑, ↓ and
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

    final isShown = !state.isLoading && state.loadError == null;
    final shuffleSongs = ref.watch(playlistsActionsProvider).onShuffleSongs;
    VoidCallback? shuffle({bool withOptions = false}) => shuffleAction(
      context,
      shuffleSongs,
      viewModel.songIds,
      listName: state.name,
      source: ListSource.playlist,
      withOptions: withOptions,
    );
    return TabPageScaffold(
      title: state.name,
      menuEntries: isShown ? _menuEntries(shuffle(withOptions: true)) : const [],
      hero: playlistHero(
        context,
        name: state.name,
        count: !isShown
            ? ''
            : state.songs.isEmpty
            ? l10n.playlistsRowSongs(0)
            : l10n.playlistsSongsAndLength(
                state.songs.length,
                playlistLength(l10n, state.duration),
              ),
        songs: state.songs,
        emptyIcon: AppIcons.queueMusic,
        onPlay: state.songs.isEmpty ? null : viewModel.play,
        onShuffle: shuffle(),
        onShuffleOptions: shuffle(withOptions: true),
      ),
      slivers: [
        if (state.isLoading)
          const SliverToBoxAdapter(child: ListSkeleton())
        else if (state.loadError != null)
          SliverToBoxAdapter(child: LoadFailedState(onRetry: () => ref.invalidate(_provider)))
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
              itemBuilder: (context, index) => _EditRow(
                song: state.songs[index],
                isFirst: index == 0,
                isLast: index == state.songs.length - 1,
                onUp: () => viewModel.moveUp(index),
                onDown: () => viewModel.moveDown(index),
                onRemove: () => _remove(index, state.songs[index]),
              ),
            )
          else
            _songList(state.songs, viewModel),
        ],
      ],
    );
  }

  /// The songs outside Edit order: selectable, with the In-list Undo strip where a deleted
  /// song was. A song may be in the playlist twice.
  Widget _songList(List<LibrarySong> songs, PlaylistViewModel viewModel) {
    final listKey = playlistListKey(widget.playlistId);
    final songIds = viewModel.songIds;
    final withStrip = SongListWithStrip.of(ref, listKey, songIds);
    final undo = ref.watch(inListUndoProvider);
    return SelectableSongList(
      listKey: listKey,
      songIds: songIds,
      child: SliverList.builder(
        itemCount: withStrip.itemCount,
        itemBuilder: (context, itemIndex) {
          if (withStrip.isStrip(itemIndex)) return InListUndoStrip(undo: undo!);
          final index = withStrip.songIndex(itemIndex);
          return PlaylistSongRow(
            song: songs[index],
            onTap: () => viewModel.play(startIndex: index),
            onRemoveFromPlaylist: () => _remove(index, songs[index]),
          );
        },
      ),
    );
  }

  List<AppMenuItem> _menuEntries(VoidCallback? shuffleOptions) {
    final l10n = AppLocalizations.of(context);
    final state = ref.read(_provider);
    final viewModel = ref.read(_provider.notifier);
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
          AppMenuItem(
            icon: AppIcons.swapVert,
            label: l10n.playlistsReorder,
            onSelected: () => viewModel.setEditing(true),
          ),
        ...songListMenuEntries(
          l10n,
          ref,
          listKey: playlistListKey(widget.playlistId),
          songIds: viewModel.songIds,
          shuffleOptions: shuffleOptions,
        ),
      ],
    );
  }

  Future<void> _remove(int index, LibrarySong song) async {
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

/// A song row in Edit order (spec §2 "Song row (edit mode)", design `.pl-edit-row`): cover,
/// title over artist, ↑, ↓ and remove (20 dp icons, 6 apart, 8 from the end). The first row's ↑
/// and the last row's ↓ are disabled.
class _EditRow extends StatelessWidget {
  const _EditRow({
    required this.song,
    required this.isFirst,
    required this.isLast,
    required this.onUp,
    required this.onDown,
    required this.onRemove,
  });

  final LibrarySong song;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onUp;
  final VoidCallback onDown;
  final VoidCallback onRemove;

  static const double _coverGap = 14;
  static const double _buttonGap = 6;
  static const double _iconSize = 20;

  /// `.row-sub { margin-top: 1px }`.
  static const double _artistGap = 1;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return Semantics(
      customSemanticsActions: {
        if (!isFirst) CustomSemanticsAction(label: l10n.playlistsMoveUp(song.title)): onUp,
        if (!isLast) CustomSemanticsAction(label: l10n.playlistsMoveDown(song.title)): onDown,
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.songRowMinHeight),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.listSide,
            AppSpacing.sm,
            AppSpacing.sm,
            AppSpacing.sm,
          ),
          child: Row(
            children: [
              SongCover(
                art: CoverArt(seedKey: '${song.id}', title: song.title),
                size: AppSizes.rowCover,
                radius: AppRadii.cover,
              ),
              const SizedBox(width: _coverGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      song.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.appText.rowTitle.copyWith(color: colors.onSurface),
                    ),
                    const SizedBox(height: _artistGap),
                    Text(
                      shownArtist(song.artist, l10n.unknownArtist),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.appText.rowSubtitle.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: _buttonGap),
              IconButton(
                tooltip: l10n.playlistsMoveUp(song.title),
                onPressed: isFirst ? null : onUp,
                iconSize: _iconSize,
                color: colors.onSurfaceVariant,
                icon: const Icon(AppIcons.arrowUpward),
              ),
              const SizedBox(width: _buttonGap),
              IconButton(
                tooltip: l10n.playlistsMoveDown(song.title),
                onPressed: isLast ? null : onDown,
                iconSize: _iconSize,
                color: colors.onSurfaceVariant,
                icon: const Icon(AppIcons.arrowDownward),
              ),
              const SizedBox(width: _buttonGap),
              IconButton(
                tooltip: l10n.playlistsRemoveSong(song.title),
                onPressed: onRemove,
                iconSize: _iconSize,
                icon: Icon(AppIcons.removeCircleOutline, color: colors.error),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
