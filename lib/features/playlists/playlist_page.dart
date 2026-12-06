import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/delete/in_list_undo.dart';
import '../../core/format/artist_name.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/selection/selectable_song_list.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/list_skeleton.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/song_cover.dart';
import '../../core/widgets/tab_page_scaffold.dart';
import '../../core/widgets/undo_snackbar.dart';
import 'playlist_editor.dart';
import 'playlist_name_sheet.dart';
import 'playlist_song.dart';
import 'playlist_view_model.dart';
import 'playlist_widgets.dart';
import 'playlists_actions.dart';
import 'playlists_page.dart';
import 'remove_from_playlist.dart';

/// A user playlist (spec §4.7, pushed view): name with "12 songs · 48 min" under it, a bar with
/// "12 songs here" and Play, the songs, and Edit order with ↑, ↓ and remove.
class PlaylistPage extends ConsumerStatefulWidget {
  const PlaylistPage({super.key, required this.playlistId, this.startEditing = false});

  final int playlistId;

  /// Opened from the playlist's ⋮ › Edit order on the Playlists page.
  final bool startEditing;

  @override
  ConsumerState<PlaylistPage> createState() => _PlaylistPageState();
}

class _PlaylistPageState extends ConsumerState<PlaylistPage> {
  NotifierProvider<PlaylistViewModel, PlaylistState> get _provider =>
      playlistViewModelProvider(widget.playlistId);

  @override
  void initState() {
    super.initState();
    if (widget.startEditing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(_provider.notifier).setEditing(true);
      });
    }
  }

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

    final minutes = state.duration.inMinutes;
    return TabPageScaffold(
      title: state.name,
      slivers: [
        SliverToBoxAdapter(
          child: state.isLoading || state.loadError != null
              ? LargePageTitle(state.name)
              : _TitleWithSubtitle(
                  title: state.name,
                  subtitle: state.songs.isEmpty
                      ? l10n.playlistsYourPlaylist
                      : l10n.playlistsSongsAndLength(state.songs.length, minutes),
                ),
        ),
        if (state.isLoading)
          const SliverToBoxAdapter(child: ListSkeleton())
        else if (state.loadError != null)
          SliverToBoxAdapter(child: LoadFailedState(onRetry: () => ref.invalidate(_provider)))
        else if (state.songs.isEmpty)
          SliverToBoxAdapter(child: _EmptyPlaylist(onMore: _menuEntries))
        else ...[
          SliverToBoxAdapter(
            child: state.isEditing
                ? SongListHeader(
                    label: l10n.playlistsMoveOrRemove,
                    buttonLabel: l10n.playlistsDone,
                    buttonIcon: AppIcons.done,
                    onButton: () => viewModel.setEditing(false),
                  )
                : SongListHeader(
                    label: l10n.playlistsSongsHere(state.songs.length),
                    buttonLabel: l10n.play,
                    buttonIcon: AppIcons.playArrow,
                    onButton: viewModel.play,
                    onShuffle: _shuffle(context, viewModel.songIds, state.name),
                    onShuffleOptions: _shuffle(
                      context,
                      viewModel.songIds,
                      state.name,
                      withOptions: true,
                    ),
                    moreLabel: l10n.playlistsMoreFor(state.name),
                    onMore: (buttonContext) =>
                        showAnchoredMenu(buttonContext, _menuEntries(buttonContext)),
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
  Widget _songList(List<PlaylistSongItem> songs, PlaylistViewModel viewModel) {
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

  List<MenuEntry> _menuEntries(BuildContext menuContext) {
    final state = ref.read(_provider);
    final viewModel = ref.read(_provider.notifier);
    return playlistMenuEntries(
      menuContext,
      ref,
      playlistId: widget.playlistId,
      name: state.name,
      songCount: state.songs.length,
      onRename: _rename,
      onEditOrder: () => viewModel.setEditing(true),
      onDelete: _delete,
    );
  }

  /// The Shuffle button's action (a plain Shuffle, or the Shuffle sheet [withOptions]), or null
  /// (no button) while unwired or empty.
  VoidCallback? _shuffle(
    BuildContext context,
    List<int> songIds,
    String listName, {
    bool withOptions = false,
  }) {
    final shuffleSongs = ref.watch(playlistsActionsProvider).onShuffleSongs;
    if (shuffleSongs == null || songIds.isEmpty) return null;
    return () => shuffleSongs(context, songIds, listName: listName, withOptions: withOptions);
  }

  Future<void> _remove(int index, PlaylistSongItem song) async {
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

  Future<void> _rename() async {
    final l10n = AppLocalizations.of(context);
    final state = ref.read(_provider);
    final name = await showPlaylistNameSheet(
      context,
      title: l10n.playlistsNameRenameTitle,
      subtitle: l10n.playlistsRowSongs(state.songs.length),
      initialName: state.name,
      confirmLabel: l10n.playlistsRename,
      renamingPlaylistId: widget.playlistId,
    );
    if (name != null && mounted) {
      await ref.read(_provider.notifier).rename(name);
    }
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final name = ref.read(_provider).name;
    // The page and its view model close; Undo goes through the editor, which stays.
    final editor = ref.read(playlistEditorProvider);
    final deleted = await ref.read(_provider.notifier).delete();
    if (!mounted) return;
    showAppSnackBar(
      context,
      message: l10n.playlistsDeleted(name),
      onUndo: () => editor.restore(deleted),
    );
    Navigator.of(context).pop();
  }
}

/// The big title with a muted line under it (design `.large-title` + `.large-sub`: 14/20, 6 under
/// the title's text, 18 above the bar).
class _TitleWithSubtitle extends StatelessWidget {
  const _TitleWithSubtitle({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  /// `.large-sub { margin-top: -14px }`, against the title's 20 below.
  static const double _lift = 14;
  static const double _bottomGap = 18;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      LargePageTitle(title),
      // Drawn 14 higher, with 14 less below, so the space it takes matches where it shows.
      Transform.translate(
        offset: const Offset(0, -_lift),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.textSide,
            0,
            AppSpacing.textSide,
            _bottomGap - _lift,
          ),
          child: Text(
            subtitle,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
          ),
        ),
      ),
    ],
  );
}

/// An empty playlist: the bar says "Empty" and keeps ⋮ (Rename, Delete), then "No songs yet"
/// with a small "Go to your songs".
class _EmptyPlaylist extends ConsumerWidget {
  const _EmptyPlaylist({required this.onMore});

  final List<MenuEntry> Function(BuildContext) onMore;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final goToSongs = ref.watch(playlistsActionsProvider).onGoToSongs;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Design `.list-head`: padding 4 16 8 20, 13/18 muted.
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.textSide,
            AppSpacing.xs,
            AppSpacing.listSide,
            AppSpacing.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l10n.playlistsEmptyBar,
                  style: context.appText.note.copyWith(color: colors.onSurfaceVariant),
                ),
              ),
              Builder(
                builder: (buttonContext) => IconButton(
                  tooltip: l10n.moreOptions,
                  icon: Icon(AppIcons.moreVert, color: colors.onSurfaceVariant),
                  onPressed: () => showAnchoredMenu(buttonContext, onMore(buttonContext)),
                ),
              ),
            ],
          ),
        ),
        EmptyState(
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

  final PlaylistSongItem song;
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
                art: CoverArt(seedKey: '${song.songId}', title: song.title),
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
