import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/queries/library_song.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/selection/selectable_song_list.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/song_cover.dart';
import '../../core/widgets/app_menu.dart';
import '../../core/widgets/song_row.dart';
import '../../core/shuffle/shuffle_split_button.dart';
import '../../platform/artwork_cache.dart';
import '../../platform/now_playing_song.dart';
import '../../shared/song_menu/song_menu.dart';
import 'add_to_playlist_sheet.dart';

/// The bar above a song list (design `.list-head`: padding 4 16 8 20): "12 songs here", then
/// an optional Shuffle and a small filled "Play", in that order, Play at the end (user decision
/// 2026-12-06, as in the design).
class SongListHeader extends StatelessWidget {
  const SongListHeader({
    super.key,
    required this.label,
    required this.buttonLabel,
    required this.onButton,
    this.buttonIcon,
    this.onShuffle,
    this.onShuffleOptions,
  });

  final String label;
  final String buttonLabel;
  final IconData? buttonIcon;
  final VoidCallback? onButton;

  /// Plays a plain Shuffle; no Shuffle button while null.
  final VoidCallback? onShuffle;

  /// The Shuffle button's ▾ (or a long-press): opens the Shuffle sheet.
  final VoidCallback? onShuffleOptions;

  @override
  Widget build(BuildContext context) {
    final words = Text(
      label,
      style: context.appText.note.copyWith(color: context.colors.onSurfaceVariant),
    );
    final buttons = [
      if (onShuffle != null) ShuffleSplitButton(onShuffle: onShuffle, onOptions: onShuffleOptions),
      PillButton(
        label: buttonLabel,
        icon: buttonIcon,
        isIconFilled: true,
        onPressed: onButton,
        isSoft: true,
      ),
    ];
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.textSide,
        AppSpacing.xs,
        AppSpacing.listSide,
        AppSpacing.sm,
      ),
      // Large text: the buttons leave too little room for the words beside them.
      child: MediaQuery.textScalerOf(context).scale(1) > 1
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.sm,
              children: [
                words,
                Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: buttons),
              ],
            )
          : Row(
              spacing: AppSpacing.sm,
              children: [
                Expanded(child: words),
                ...buttons,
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
    this.startsSelection = true,
    this.moreBuilder,
  });

  final LibrarySong song;

  /// Null while songs are dragged.
  final VoidCallback? onTap;

  /// See [SongRow.startsSelection] and [SongRow.moreBuilder].
  final bool startsSelection;
  final Widget Function(Widget more)? moreBuilder;

  /// Takes this row out of the playlist (with Undo); null outside a user playlist.
  final VoidCallback? onRemoveFromPlaylist;

  /// For a 52 dp cover at up to 3× density.
  static const int _artworkPx = 160;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Null while another song plays.
    final isPlaying = ref.watch(
      nowPlayingSongProvider.select(
        (state) => state.value?.songId == song.id ? state.value?.isPlaying : null,
      ),
    );
    return Builder(
      builder: (rowContext) => SongRow(
        title: song.title,
        artist: song.artist,
        duration: Duration(milliseconds: song.durationMs),
        cover: CoverArt(seedKey: '${song.id}', title: song.title),
        artwork: artworkProvider((mediaStoreId: song.mediaStoreId, sizePx: _artworkPx)),
        isNowPlaying: isPlaying != null,
        isPlaying: isPlaying ?? false,
        onTap: onTap,
        onMore: () => showRowMenu(rowContext, _menuItems(rowContext, ref)),
        songId: song.id,
        startsSelection: startsSelection,
        moreBuilder: moreBuilder,
      ),
    );
  }

  /// The items every page has, and Remove from playlist.
  List<AppMenuItem> _menuItems(BuildContext rowContext, WidgetRef ref) => songMenuItems(
    rowContext,
    ref,
    songId: song.id,
    album: song.album.trim(),
    artist: song.artist.trim(),
    onAddToPlaylist: () =>
        showAddToPlaylistSheet(rowContext, songId: song.id, songTitle: song.title),
    beforeDelete: onRemoveFromPlaylist == null
        ? null
        : AppMenuItem(
            icon: AppIcons.removeCircleOutline,
            label: AppLocalizations.of(rowContext).playlistsRemoveFromPlaylist,
            onSelected: onRemoveFromPlaylist!,
          ),
  );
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
