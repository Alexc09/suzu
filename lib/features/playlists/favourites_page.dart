import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/delete/in_list_undo.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/selection/selectable_song_list.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/list_skeleton.dart';
import '../../core/widgets/tab_page_scaffold.dart';
import 'favourites_view_model.dart';
import 'playlist_widgets.dart';
import 'playlists_actions.dart';

/// The Favourites list, for selection mode and the In-list Undo strip.
const Object favouritesListKey = 'favourites';

/// Favourites as a song list (spec §4.6, pushed from Playlists › Favourites): newest heart first,
/// Play, and ⋮ › Export.
class FavouritesPage extends ConsumerWidget {
  const FavouritesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(favouritesViewModelProvider);
    final viewModel = ref.read(favouritesViewModelProvider.notifier);
    final shuffleSongs = ref.watch(playlistsActionsProvider).onShuffleSongs;
    final exportFavourites = ref.watch(playlistsActionsProvider).onExportFavourites;
    final title = l10n.playlistsFavourites;
    final songIds = viewModel.songIds;
    final withStrip = SongListWithStrip.of(ref, favouritesListKey, songIds);
    final undo = ref.watch(inListUndoProvider);

    return TabPageScaffold(
      title: title,
      slivers: [
        SliverToBoxAdapter(child: LargePageTitle(title)),
        if (state.isLoading)
          const SliverToBoxAdapter(child: ListSkeleton())
        else if (state.loadError != null)
          SliverToBoxAdapter(
            child: LoadFailedState(onRetry: () => ref.invalidate(favouritesViewModelProvider)),
          )
        else if (state.songs.isEmpty)
          SliverToBoxAdapter(
            child: EmptyState(
              icon: AppIcons.favorite,
              title: l10n.playlistsFavouritesEmptyTitle,
              message: l10n.playlistsFavouritesEmptyText,
            ),
          )
        else ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.textSide,
                0,
                AppSpacing.textSide,
                AppSpacing.md,
              ),
              child: Text(
                l10n.playlistsRowSongs(state.songs.length),
                style: context.appText.note.copyWith(color: context.colors.onSurfaceVariant),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SongListHeader(
              label: l10n.playlistsSongsHere(state.songs.length),
              buttonLabel: l10n.play,
              buttonIcon: AppIcons.playArrow,
              onButton: () => viewModel.play(listName: title),
              onShuffle: shuffleSongs == null || state.songs.isEmpty
                  ? null
                  : () => shuffleSongs(context, viewModel.songIds, listName: title),
              onShuffleOptions: shuffleSongs == null || state.songs.isEmpty
                  ? null
                  : () => shuffleSongs(
                      context,
                      viewModel.songIds,
                      listName: title,
                      withOptions: true,
                    ),
              moreLabel: l10n.playlistsMoreFor(title),
              onMore: exportFavourites == null
                  ? null
                  : (buttonContext) => showAnchoredMenu(buttonContext, [
                      (
                        icon: AppIcons.fileExport,
                        label: l10n.playlistsExport,
                        onSelected: () => exportFavourites(context),
                      ),
                    ]),
            ),
          ),
          SelectableSongList(
            listKey: favouritesListKey,
            songIds: songIds,
            child: SliverList.builder(
              itemCount: withStrip.itemCount,
              itemBuilder: (context, itemIndex) {
                if (withStrip.isStrip(itemIndex)) return InListUndoStrip(undo: undo!);
                final index = withStrip.songIndex(itemIndex);
                return PlaylistSongRow(
                  song: state.songs[index],
                  onTap: () => viewModel.play(startIndex: index, listName: title),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}
