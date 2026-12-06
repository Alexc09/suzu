import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/delete/delete_songs_seam.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/selection/selectable_song_list.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/song_cover.dart';
import '../../core/widgets/song_menu.dart';
import '../../core/widgets/song_row.dart';
import '../../core/shuffle/shuffle_split_button.dart';
import 'add_to_playlist_sheet.dart';
import 'playlist_song.dart';
import 'playlists_actions.dart';

/// The bar above a song list (design `.list-head`: padding 4 16 8 20): "12 songs here", then ⋮,
/// an optional Shuffle and a small filled "Play", in that order, Play at the end (user decision
/// 2026-12-06, as in the design). In edit mode it says "Move or remove songs" with a small "Done".
class SongListHeader extends StatelessWidget {
  const SongListHeader({
    super.key,
    required this.label,
    required this.buttonLabel,
    required this.onButton,
    this.buttonIcon,
    this.onMore,
    this.moreLabel,
    this.onShuffle,
    this.onShuffleOptions,
  });

  final String label;
  final String buttonLabel;
  final IconData? buttonIcon;
  final VoidCallback? onButton;
  final void Function(BuildContext buttonContext)? onMore;
  final String? moreLabel;

  /// Plays a plain Shuffle; no Shuffle button while null.
  final VoidCallback? onShuffle;

  /// The Shuffle button's ▾ (or a long-press): opens the Shuffle sheet.
  final VoidCallback? onShuffleOptions;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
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
              label,
              style: context.appText.note.copyWith(color: colors.onSurfaceVariant),
            ),
          ),
          if (onMore != null)
            Builder(
              builder: (buttonContext) => IconButton(
                onPressed: () => onMore!(buttonContext),
                tooltip: moreLabel,
                icon: Icon(AppIcons.moreVert, color: colors.onSurfaceVariant),
              ),
            ),
          if (onShuffle != null) ...[
            ShuffleSplitButton(onShuffle: onShuffle, onOptions: onShuffleOptions),
            const SizedBox(width: AppSpacing.sm),
          ],
          PillButton(label: buttonLabel, icon: buttonIcon, onPressed: onButton, isSmall: true),
        ],
      ),
    );
  }
}

/// A square 52 icon tile, radius 12 (spec §2 "Icon tile"); [isPrimary] uses `primary`.
class IconTile extends StatelessWidget {
  const IconTile({super.key, required this.icon, this.isPrimary = false, this.isFilled = false});

  final IconData icon;
  final bool isPrimary;
  final bool isFilled;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: AppSizes.rowCover,
      height: AppSizes.rowCover,
      decoration: BoxDecoration(
        color: isPrimary ? colors.primary : colors.secondaryContainer,
        borderRadius: BorderRadius.circular(AppRadii.cover),
      ),
      child: Icon(
        icon,
        fill: isFilled ? 1 : 0,
        color: isPrimary ? colors.onPrimary : colors.onSecondaryContainer,
      ),
    );
  }
}

/// One menu entry: what it says and what it does.
typedef MenuEntry = ({IconData icon, String label, VoidCallback onSelected});

/// Opens the design's menu under [anchorContext]'s widget, right-aligned (spec §2 "Menu").
/// Like the song menu, it opens on the app's top navigator, so a menu from a low row covers the
/// mini player and the nav bar instead of going under them, and drops its top and bottom padding
/// in landscape (review R2-F04).
Future<void> showAnchoredMenu(BuildContext anchorContext, List<MenuEntry> entries) async {
  final box = anchorContext.findRenderObject()! as RenderBox;
  final overlay =
      Overlay.of(anchorContext, rootOverlay: true).context.findRenderObject()! as RenderBox;
  final screen = MediaQuery.sizeOf(anchorContext);
  final isLandscape = screen.width > screen.height;
  final topLeft = box.localToGlobal(Offset.zero, ancestor: overlay);
  final bottomRight = box.localToGlobal(box.size.bottomRight(Offset.zero), ancestor: overlay);
  final position = RelativeRect.fromRect(
    Rect.fromPoints(topLeft, bottomRight),
    Offset.zero & overlay.size,
  );
  final colors = anchorContext.colors;
  final picked = await showMenu<int>(
    context: anchorContext,
    position: position,
    useRootNavigator: true,
    menuPadding: isLandscape ? EdgeInsets.zero : null,
    items: [
      for (var i = 0; i < entries.length; i++)
        PopupMenuItem<int>(
          value: i,
          child: Row(
            children: [
              Icon(entries[i].icon, size: 20, color: colors.onSurfaceVariant),
              const SizedBox(width: AppSpacing.md),
              Flexible(child: Text(entries[i].label)),
            ],
          ),
        ),
    ],
  );
  if (picked != null) entries[picked].onSelected();
}

/// A song row with the song menu (spec §3 "Song ⋮"): Play next · Add to end of queue · Add to
/// playlist… · Go to album · Go to artist · Remove from playlist (on a playlist page) · Delete
/// from phone. Entries whose callback is not wired yet are hidden. Selectable inside a
/// [SelectableSongList]. The menu opens next to the ⋮, like every other song menu.
class PlaylistSongRow extends ConsumerWidget {
  const PlaylistSongRow({
    super.key,
    required this.song,
    required this.onTap,
    this.onRemoveFromPlaylist,
  });

  final PlaylistSongItem song;
  final VoidCallback onTap;

  /// Takes this row out of the playlist (with Undo); null outside a user playlist.
  final VoidCallback? onRemoveFromPlaylist;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Builder(
    builder: (rowContext) => SongRow(
      title: song.title,
      artist: song.artist,
      duration: Duration(milliseconds: song.durationMs),
      cover: CoverArt(seedKey: '${song.songId}', title: song.title),
      onTap: onTap,
      onMore: () => showSongMenu(rowContext, [
        for (final entry in songMenuEntries(
          rowContext,
          ref,
          song,
          onRemoveFromPlaylist: onRemoveFromPlaylist,
        ))
          SongMenuItem(icon: entry.icon, label: entry.label, onSelected: entry.onSelected),
      ]),
      songId: song.songId,
    ),
  );
}

/// [context] is the row's, inside its list, so a delete knows where the row was.
List<MenuEntry> songMenuEntries(
  BuildContext context,
  WidgetRef ref,
  PlaylistSongItem song, {
  VoidCallback? onRemoveFromPlaylist,
}) {
  final l10n = AppLocalizations.of(context);
  final actions = ref.read(playlistsActionsProvider);
  final playNext = actions.onPlayNext;
  final addToEnd = actions.onAddToEnd;
  final goToAlbum = actions.onGoToAlbum;
  final goToArtist = actions.onGoToArtist;
  final editTags = actions.onEditTags;
  final trimSong = actions.onTrimSong;
  final deleteSongs = ref.read(deleteSongsProvider);
  final place = SelectableSongList.readPlaceOf(context);
  return [
    if (playNext != null)
      (
        icon: AppIcons.playlistPlay,
        label: l10n.playlistsPlayNext,
        onSelected: () => playNext([song.songId]),
      ),
    if (addToEnd != null)
      (
        icon: AppIcons.queueMusic,
        label: l10n.playlistsAddToEnd,
        onSelected: () => addToEnd([song.songId]),
      ),
    (
      icon: AppIcons.playlistAdd,
      label: l10n.playlistsAddToPlaylist,
      onSelected: () => showAddToPlaylistSheet(context, songId: song.songId, songTitle: song.title),
    ),
    if (goToAlbum != null)
      (
        icon: AppIcons.album,
        label: l10n.playlistsGoToAlbum,
        onSelected: () => goToAlbum(context, song.songId),
      ),
    if (goToArtist != null)
      (
        icon: AppIcons.artist,
        label: l10n.playlistsGoToArtist,
        onSelected: () => goToArtist(context, song.songId),
      ),
    if (editTags != null)
      (
        icon: AppIcons.edit,
        label: l10n.tagEditorMenuItem,
        onSelected: () => editTags(context, [song.songId]),
      ),
    if (trimSong != null)
      (
        icon: AppIcons.contentCut,
        label: l10n.trimSongMenu,
        onSelected: () => trimSong(context, song.songId),
      ),
    if (onRemoveFromPlaylist != null)
      (
        icon: AppIcons.removeCircleOutline,
        label: l10n.playlistsRemoveFromPlaylist,
        onSelected: onRemoveFromPlaylist,
      ),
    (
      icon: AppIcons.delete,
      label: l10n.deleteFromPhone,
      onSelected: () => deleteSongs(context, [song.songId], place: place),
    ),
  ];
}

/// The load-failed state of a playlist screen, with "Try again".
class LoadFailedState extends StatelessWidget {
  const LoadFailedState({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return EmptyState(
      icon: AppIcons.errorIcon,
      title: l10n.playlistsLoadFailed,
      actions: [
        PillButton(label: l10n.playlistsTryAgain, onPressed: onRetry, style: PillButtonStyle.tonal),
      ],
    );
  }
}
