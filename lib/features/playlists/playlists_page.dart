import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/settings/ai_enabled.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/action_rows.dart';
import '../../core/widgets/app_menu.dart';
import '../../core/widgets/list_skeleton.dart';
import '../../core/widgets/long_sliver_list.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/row_highlight.dart';
import '../../core/widgets/tab_page_scaffold.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../data/providers.dart';
import '../../core/shuffle/list_source.dart';
import '../../core/widgets/save_or_tell.dart';
import '../../data/smart_playlist_providers.dart';
import 'import/playlist_import_flow.dart';
import 'import/playlist_import_view_model.dart';
import '../../shared/song_lists/playlist_length.dart';
import 'playlist_menu.dart';
import 'playlist_name_sheet.dart';
import 'playlist_names.dart';
import 'playlist_routes.dart';
import 'playlist_row_gestures.dart';
import 'playlist_widgets.dart';
import 'playlists_actions.dart';
import 'playlists_view_model.dart';
import 'smart/cover_stack.dart';
import 'smart/smart_navigation.dart';
import 'smart/smart_playlist_data.dart';
import 'smart/smart_section.dart';

/// The Playlists tab (spec §4.8, design `tonal-app.js` renderPlaylists): New playlist,
/// Favourites, the user's playlists, then the Smart playlists section.
class PlaylistsPage extends ConsumerWidget {
  const PlaylistsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(playlistsViewModelProvider);
    final exportAll = ref.watch(playlistsActionsProvider).onExportAllPlaylists;
    final exportFavourites = ref.watch(playlistsActionsProvider).onExportFavourites;
    final isAiOn = ref.watch(aiEnabledProvider);
    // Watched so the import's state lives as long as the page (its sheet outlives the menu).
    ref.watch(playlistImportViewModelProvider);

    return TabPageScaffold(
      title: l10n.navPlaylists,
      menuEntries: [
        AppMenuItem(
          icon: AppIcons.fileOpen,
          label: l10n.playlistImportMenu,
          onSelected: () =>
              importPlaylist(context, ref, openPlaylist: (id) => openPlaylistPage(context, id)),
        ),
        if (exportAll != null && state.canExportAll)
          AppMenuItem(
            icon: AppIcons.fileExport,
            label: l10n.playlistsExportAll,
            onSelected: () => exportAll(context),
          ),
      ],
      slivers: [
        // An action, not a playlist: a dashed row (design 2026-12-21).
        SliverToBoxAdapter(
          child: ActionRows(
            top: AppSpacing.xs,
            children: [
              ActionRowButton(
                icon: AppIcons.add,
                title: l10n.playlistsNew,
                onTap: () => _newPlaylist(context, ref),
              ),
            ],
          ),
        ),
        SliverToBoxAdapter(
          child: HoldMenu(
            // Favourites can only be exported, and only with songs in it.
            entries: (_) => [
              if (exportFavourites != null && state.favouriteCount > 0)
                AppMenuItem(
                  icon: AppIcons.fileExport,
                  label: l10n.playlistsExport,
                  onSelected: () => exportFavourites(context),
                ),
            ],
            child: _TileRow(
              tile: const IconTile(icon: AppIcons.favorite, isPrimary: true, isFilled: true),
              title: l10n.playlistsFavourites,
              // The hint only while it is empty; then its count, like the other rows.
              subtitle: state.favouriteCount == 0
                  ? l10n.playlistsFavouritesHint
                  : l10n.playlistsRowSongs(state.favouriteCount),
              trailing: const Icon(AppIcons.chevronRight),
              onTap: () => openFavouritesPage(context),
            ),
          ),
        ),
        if (state.isLoading)
          const SliverToBoxAdapter(child: ListSkeleton(rowCount: 3))
        else if (state.loadError != null)
          SliverToBoxAdapter(
            child: LoadFailedState(onRetry: () => ref.invalidate(playlistsViewModelProvider)),
          )
        else if (state.playlists.isEmpty)
          SliverToBoxAdapter(
            // Design `.note`: padding 12 20, 14/20.
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.textSide,
                vertical: AppSpacing.md,
              ),
              child: Text(
                l10n.playlistsNone,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
              ),
            ),
          )
        else
          LongSliverList.builder(
            itemCount: state.playlists.length,
            itemBuilder: (context, index) => _PlaylistRow(playlist: state.playlists[index]),
          ),
        SliverToBoxAdapter(
          child: SmartPlaylistsSection(
            newRow: ActionRows(
              children: [
                ActionRowButton(
                  icon: AppIcons.add,
                  title: l10n.smartNew,
                  subtitle: isAiOn ? l10n.smartNewHint : l10n.smartNewHintAiOff,
                  onTap: () => openSmartBuilder(context, ref),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _newPlaylist(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final viewModel = ref.read(playlistsViewModelProvider.notifier);
    // Names are unique across normal and smart playlists (user decision 2026-12-06).
    final takenNames = [
      for (final p in ref.read(playlistsViewModelProvider).playlists) p.name,
      for (final p in ref.read(smartPlaylistsProvider).value ?? const <SmartPlaylist>[]) p.name,
    ];
    final name = await showPlaylistNameSheet(
      context,
      title: l10n.playlistsNameNewTitle,
      subtitle: l10n.playlistsNameNewSubtitle,
      initialName: suggestPlaylistName(l10n.playlistsNew, l10n.playlistsNewNumbered, takenNames),
      confirmLabel: l10n.playlistsCreate,
    );
    if (name == null || !context.mounted) return;
    final id = await saveOrTell(context, () => viewModel.create(name));
    if (id == null || !context.mounted) return;
    showAppSnackBar(
      context,
      message: l10n.playlistsCreated(name),

      action: (label: l10n.playlistsOpen, onPressed: () => openPlaylistPage(context, id)),
    );
  }
}

/// One of the user's playlists: hold it for its menu, tap its cover to play it, tap the rest to
/// open it.
class _PlaylistRow extends ConsumerWidget {
  const _PlaylistRow({required this.playlist});

  final PlaylistRowItem playlist;

  /// Design `.pm-cover { left: 10px; width: 64px; height: 60px }`.
  static const double _playStart = 10;
  static const Size _playSize = Size(64, 60);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final songsById = ref.watch(presentSongsByIdProvider).value ?? const {};
    final covers = [for (final id in playlist.coverSongIds) ?songsById[id]];
    return HoldMenu(
      entries: (_) => playlistMenuEntries(
        context,
        ref,
        playlistId: playlist.id,
        name: playlist.name,
        songCount: playlist.songCount,
      ),
      coverStart: _playStart,
      cover: CoverPlayButton(
        name: playlist.name,
        size: _playSize,
        onPlay: () => _play(context, ref),
      ),
      child: _TileRow(
        tile: covers.isEmpty
            ? const IconTile(icon: AppIcons.queueMusic)
            : CoverStack(
                songs: covers,
                sizes: CoverStackSizes.playlistRow,
                ringColor: context.colors.surface,
              ),
        title: playlist.name,
        subtitle: playlist.songCount == 0
            ? l10n.playlistsRowSongs(0)
            : l10n.playlistsSongsAndLength(
                playlist.songCount,
                playlistLength(l10n, playlist.totalDuration),
              ),
        onTap: () => openPlaylistPage(context, playlist.id),
      ),
    );
  }

  Future<void> _play(BuildContext context, WidgetRef ref) async {
    final play = ref.read(playlistsActionsProvider).onPlaySongs;
    final songIds = await ref.read(playlistRepositoryProvider).presentSongIds(playlist.id);
    if (!context.mounted) return;
    playWholePlaylist(
      context,
      play,
      songIds,
      name: playlist.name,
      source: ListSource.playlist,
      listId: playlist.id,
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

  /// `.row { gap: 14px }`.
  static const double _gap = 14;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.appText;
    return Pressable(
      isButton: true,
      onTap: onTap,
      pressedScale: 1,
      overlayColor: rowHighlightOf(context),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.songRowMinHeight),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.listSide,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              tile,
              const SizedBox(width: _gap),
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
                        style: text.rowSubtitle.copyWith(color: colors.onSurfaceVariant),
                      ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: _gap),
                IconTheme.merge(
                  data: IconThemeData(color: colors.onSurfaceVariant),
                  child: trailing!,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
