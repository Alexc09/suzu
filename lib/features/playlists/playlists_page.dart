import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/list_skeleton.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/tab_page_scaffold.dart';
import '../../core/widgets/undo_snackbar.dart';
import 'favourites_page.dart';
import 'import/playlist_import_flow.dart';
import 'import/playlist_import_view_model.dart';
import 'playlist_name_sheet.dart';
import 'playlist_page.dart';
import 'playlist_widgets.dart';
import 'playlists_actions.dart';
import 'playlists_view_model.dart';

/// The Playlists tab (spec §4.8): New playlist, Favourites, then the user's playlists. Smart
/// playlists are left out of milestone 1: the data layer has no rules for them yet (§0).
class PlaylistsPage extends ConsumerWidget {
  const PlaylistsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(playlistsViewModelProvider);
    final exportAll = ref.watch(playlistsActionsProvider).onExportAllPlaylists;
    // Watched so the import's state lives as long as the page (its sheet outlives the menu).
    ref.watch(playlistImportViewModelProvider);

    return TabPageScaffold(
      title: l10n.navPlaylists,
      topBarActions: [
        Builder(
          builder: (buttonContext) => IconButton(
            tooltip: l10n.playlistsMoreOptions,
            icon: const Icon(AppIcons.moreVert),
            onPressed: () => showAnchoredMenu(buttonContext, [
              (
                icon: AppIcons.fileOpen,
                label: l10n.playlistImportMenu,
                onSelected: () => importPlaylist(
                  context,
                  ref,
                  openPlaylist: (id) => openPlaylistPage(context, id),
                ),
              ),
              if (exportAll != null && state.canExportAll)
                (
                  icon: AppIcons.fileExport,
                  label: l10n.playlistsExportAll,
                  onSelected: () => exportAll(context),
                ),
            ]),
          ),
        ),
      ],
      slivers: [
        SliverToBoxAdapter(
          child: _TileRow(
            tile: const IconTile(icon: AppIcons.add),
            title: l10n.playlistsNew,
            onTap: () => _newPlaylist(context, ref),
          ),
        ),
        SliverToBoxAdapter(
          child: _TileRow(
            tile: const IconTile(
              icon: AppIcons.favorite,
              isPrimary: true,
              isFilled: true,
            ),
            title: l10n.playlistsFavourites,
            subtitle: l10n.playlistsFavouritesHint,
            trailing: const Icon(AppIcons.chevronRight),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const FavouritesPage()),
            ),
          ),
        ),
        if (state.isLoading)
          const SliverToBoxAdapter(child: ListSkeleton(rowCount: 3))
        else if (state.loadError != null)
          SliverToBoxAdapter(
            child: LoadFailedState(
              onRetry: () => ref.invalidate(playlistsViewModelProvider),
            ),
          )
        else if (state.playlists.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.textSide,
                AppSpacing.md,
                AppSpacing.textSide,
                0,
              ),
              child: Text(
                l10n.playlistsNone,
                style: context.appText.note.copyWith(
                  color: context.colors.onSurfaceVariant,
                ),
              ),
            ),
          )
        else
          SliverList.builder(
            itemCount: state.playlists.length,
            itemBuilder: (context, index) =>
                _PlaylistRow(playlist: state.playlists[index]),
          ),
      ],
    );
  }

  Future<void> _newPlaylist(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final viewModel = ref.read(playlistsViewModelProvider.notifier);
    final name = await showPlaylistNameSheet(
      context,
      title: l10n.playlistsNameNewTitle,
      subtitle: l10n.playlistsNameNewSubtitle,
      initialName: viewModel.suggestName(
        l10n.playlistsNew,
        l10n.playlistsNewNumbered,
      ),
      confirmLabel: l10n.playlistsCreate,
    );
    if (name == null) return;
    final id = await viewModel.create(name);
    if (!context.mounted) return;
    showAppSnackBar(
      context,
      message: l10n.playlistsCreated(name),
      actionLabel: l10n.playlistsOpen,
      onUndo: () => openPlaylistPage(context, id),
    );
  }
}

/// Pushes a user playlist page in the current tab.
void openPlaylistPage(
  BuildContext context,
  int playlistId, {
  bool startEditing = false,
}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) =>
        PlaylistPage(playlistId: playlistId, startEditing: startEditing),
  ),
);

/// The menu of one playlist (spec §3 "Playlist ⋮"): Rename · Edit order · Export · Delete.
List<MenuEntry> playlistMenuEntries(
  BuildContext context,
  WidgetRef ref, {
  required int playlistId,
  required String name,
  required int songCount,
  required VoidCallback onRename,
  required VoidCallback onEditOrder,
  required VoidCallback onDelete,
}) {
  final l10n = AppLocalizations.of(context);
  final export = ref.read(playlistsActionsProvider).onExportPlaylist;
  return [
    (icon: AppIcons.edit, label: l10n.playlistsRename, onSelected: onRename),
    if (songCount > 0)
      (
        icon: AppIcons.swapVert,
        label: l10n.playlistsEditOrder,
        onSelected: onEditOrder,
      ),
    if (export != null && songCount > 0)
      (
        icon: AppIcons.fileExport,
        label: l10n.playlistsExport,
        onSelected: () => export(context, playlistId),
      ),
    (icon: AppIcons.delete, label: l10n.playlistsDelete, onSelected: onDelete),
  ];
}

class _PlaylistRow extends ConsumerWidget {
  const _PlaylistRow({required this.playlist});

  final PlaylistRowItem playlist;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return _TileRow(
      tile: const IconTile(icon: AppIcons.queueMusic),
      title: playlist.name,
      subtitle: l10n.playlistsRowSongs(playlist.songCount),
      onTap: () => openPlaylistPage(context, playlist.id),
      trailing: Builder(
        builder: (buttonContext) => IconButton(
          tooltip: l10n.playlistsMoreFor(playlist.name),
          icon: const Icon(AppIcons.moreVert),
          onPressed: () => showAnchoredMenu(
            buttonContext,
            playlistMenuEntries(
              context,
              ref,
              playlistId: playlist.id,
              name: playlist.name,
              songCount: playlist.songCount,
              onRename: () => _rename(context, ref),
              onEditOrder: () =>
                  openPlaylistPage(context, playlist.id, startEditing: true),
              onDelete: () => _delete(context, ref),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _rename(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final viewModel = ref.read(playlistsViewModelProvider.notifier);
    final name = await showPlaylistNameSheet(
      context,
      title: l10n.playlistsNameRenameTitle,
      subtitle: l10n.playlistsRowSongs(playlist.songCount),
      initialName: playlist.name,
      confirmLabel: l10n.playlistsRename,
    );
    if (name != null) await viewModel.rename(playlist.id, name);
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final viewModel = ref.read(playlistsViewModelProvider.notifier);
    final deleted = await viewModel.delete(playlist);
    if (!context.mounted) return;
    showAppSnackBar(
      context,
      message: l10n.playlistsDeleted(playlist.name),
      onUndo: () => viewModel.undoDelete(deleted),
    );
  }
}

/// A row with a 52 tile, a title, an optional subtitle and trailing widget (spec §2 "Playlist
/// row" and §4.8's New playlist and Favourites rows).
class _TileRow extends StatelessWidget {
  const _TileRow({
    required this.tile,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.trailing,
  });

  final Widget tile;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.appText;
    return Pressable(
      onTap: onTap,
      pressedScale: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.songRowMinHeight),
        child: Padding(
          padding: EdgeInsetsDirectional.only(
            start: AppSpacing.listSide,
            end: trailing == null ? AppSpacing.listSide : AppSpacing.xs,
            top: AppSpacing.sm,
            bottom: AppSpacing.sm,
          ),
          child: Row(
            children: [
              tile,
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.rowTitle.copyWith(color: colors.onSurface),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.rowSubtitle.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              if (trailing != null)
                IconTheme.merge(
                  data: IconThemeData(color: colors.onSurfaceVariant),
                  child: trailing!,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
