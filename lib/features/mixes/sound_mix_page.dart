import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/delete/delete_songs_seam.dart';
import '../../core/delete/in_list_undo.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/navigation/list_place.dart';
import '../../core/shuffle/list_source.dart';
import '../../core/selection/selectable_song_list.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/list_skeleton.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/song_cover.dart';
import '../../core/widgets/app_menu.dart';
import '../../core/widgets/long_sliver_list.dart';
import '../../core/widgets/song_row.dart';
import '../../core/widgets/tab_page_scaffold.dart';
import '../../core/shuffle/shuffle_split_button.dart';
import '../../data/database/app_database.dart';
import '../../platform/artwork_cache.dart';
import 'mix_wording.dart';
import 'mixes_host.dart';
import 'mixes_view_model.dart';
import 'sound_mix_actions.dart';
import 'sound_mix_header.dart';

/// One sound mix (spec §4.3): its covers and guesses, Play and Shuffle, and every song.
/// The page of the mix with [mixIndex]. Every way to open one goes through this: the route carries
/// its [ListPlace].
Route<void> soundMixRoute(int mixIndex) => MaterialPageRoute<void>(
  settings: RouteSettings(arguments: ListPlace(ListSource.mix, mixIndex)),
  builder: (_) => SoundMixPage(mixIndex: mixIndex),
);

class SoundMixPage extends ConsumerWidget {
  const SoundMixPage({super.key, required this.mixIndex});

  final int mixIndex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final mixes = ref.watch(mixesViewModelProvider);
    final songs = ref.watch(soundMixSongsProvider(mixIndex));
    final mix = mixes.value?.mix(mixIndex);
    if (mixes.hasError || songs.hasError || (mixes.hasValue && mix == null)) {
      return TabPageScaffold(
        title: l10n.mixesOneTitle,
        hasLargeTitle: false,
        slivers: [
          SliverToBoxAdapter(
            child: EmptyState(
              icon: AppIcons.errorIcon,
              title: l10n.mixesLoadError,
              actions: [
                PillButton(
                  label: l10n.mixesTryAgain,
                  icon: AppIcons.refresh,
                  style: PillButtonStyle.tonal,
                  onPressed: () {
                    ref.invalidate(mixesViewModelProvider);
                    ref.invalidate(soundMixSongsProvider(mixIndex));
                  },
                ),
              ],
            ),
          ),
        ],
      );
    }
    final songList = songs.value;
    if (mix == null || songList == null) {
      return TabPageScaffold(
        title: l10n.mixesOneTitle,
        hasLargeTitle: false,
        buildsAheadOnlyOnceOpen: true,
        slivers: const [SliverToBoxAdapter(child: ListSkeleton())],
      );
    }
    final title = mix.fullTitle(l10n);
    // "Playing from" names the mix by its mood only, without its song names.
    final listName = mix.moodName(l10n);
    final host = ref.read(mixesHostProvider);
    final songIds = [for (final song in songList) song.id];
    final listKey = ('mix', mixIndex);
    final withStrip = SongListWithStrip.of(ref, listKey, songIds);
    final undo = ref.watch(inListUndoProvider);
    return TabPageScaffold(
      title: mix.namesTitle(l10n),
      buildsAheadOnlyOnceOpen: true,
      menuEntries: [
        if (songIds.isNotEmpty)
          AppMenuItem(
            icon: AppIcons.fileExport,
            label: l10n.playlistsExport,
            onSelected: () => host.exportMix(context, title: title, songIds: songIds),
          ),
      ],
      slivers: [
        SliverToBoxAdapter(
          child: SoundMixHeader(mix: mix, songCount: songList.length),
        ),
        SliverToBoxAdapter(
          child: _PlayRow(
            songCount: songList.length,
            onPlay: songIds.isEmpty
                ? null
                : () => host.playSongs(
                    songIds,
                    listName: listName,
                    source: ListSource.mix,
                    listId: mixIndex,
                  ),
            onShuffle: songIds.isEmpty
                ? null
                : () => host.shuffleSongs(
                    context,
                    songIds,
                    listName: listName,
                    source: ListSource.mix,
                    listId: mixIndex,
                  ),
            onShuffleOptions: songIds.isEmpty
                ? null
                : () => host.shuffleSongs(
                    context,
                    songIds,
                    listName: listName,
                    withOptions: true,
                    source: ListSource.mix,
                    listId: mixIndex,
                  ),
          ),
        ),
        SelectableSongList(
          listKey: listKey,
          songIds: songIds,
          child: LongSliverList.builder(
            itemCount: withStrip.itemCount,
            itemBuilder: (context, itemIndex) {
              if (withStrip.isStrip(itemIndex)) return InListUndoStrip(undo: undo!);
              final index = withStrip.songIndex(itemIndex);
              return _MixSongRow(
                song: songList[index],
                onTap: () => host.playSongs(
                  songIds,
                  listName: listName,
                  startIndex: index,
                  source: ListSource.mix,
                  listId: mixIndex,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _PlayRow extends StatelessWidget {
  const _PlayRow({
    required this.songCount,
    required this.onPlay,
    required this.onShuffle,
    required this.onShuffleOptions,
  });

  final int songCount;
  final VoidCallback? onPlay;
  final VoidCallback? onShuffle;
  final VoidCallback? onShuffleOptions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final count = Text(
      l10n.songCount(songCount),
      style: context.appText.rowSubtitle.copyWith(color: context.colors.onSurfaceVariant),
    );
    // Shuffle first and Play at the end, as on every list page.
    final buttons = [
      ShuffleSplitButton(onShuffle: onShuffle, onOptions: onShuffleOptions),
      PillButton(
        label: l10n.mixesPlay,
        icon: AppIcons.playArrow,
        isIconFilled: true,
        isSoft: true,
        onPressed: onPlay,
      ),
    ];
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(AppSpacing.textSide, 4, AppSpacing.listSide, 8),
      // Large text: the buttons leave too little room for the count beside them.
      child: MediaQuery.textScalerOf(context).scale(1) > 1
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.sm,
              children: [
                count,
                Wrap(spacing: AppSpacing.xs, runSpacing: AppSpacing.sm, children: buttons),
              ],
            )
          : Row(
              spacing: AppSpacing.xs,
              children: [
                Expanded(child: count),
                ...buttons,
              ],
            ),
    );
  }
}

class _MixSongRow extends ConsumerWidget {
  const _MixSongRow({required this.song, required this.onTap});

  final Song song;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isNowPlaying = ref.watch(
      mixesPlayerStateProvider.select((s) => s.value?.currentSongId == song.id),
    );
    final isPlaying =
        isNowPlaying &&
        ref.watch(mixesPlayerStateProvider.select((s) => s.value?.isPlaying ?? false));
    return SongRow(
      title: song.title,
      artist: song.artist,
      duration: Duration(milliseconds: song.durationMs),
      cover: CoverArt(seedKey: '${song.id}', title: song.title),
      artwork: artworkProvider((mediaStoreId: song.mediaStoreId, sizePx: mixArtworkPx)),
      isNowPlaying: isNowPlaying,
      isPlaying: isPlaying,
      onTap: onTap,
      onMore: () => _showSongMenu(context, ref, l10n),
      songId: song.id,
    );
  }

  /// Play next · Add to end of queue · Delete from phone, in the shared song menu (it opens on the
  /// top navigator, so the mini player and the nav bar never hide it). [context] is the row's,
  /// inside its list, so a delete knows where the row was.
  Future<void> _showSongMenu(BuildContext context, WidgetRef ref, AppLocalizations l10n) {
    final deleteSongs = ref.read(deleteSongsProvider);
    final place = SelectableSongList.readPlaceOf(context);
    Future<void> queue({required bool playsNext}) async {
      if (!context.mounted) return;
      await queueSongFromMix(
        context,
        ref,
        songId: song.id,
        songTitle: song.title,
        playsNext: playsNext,
      );
    }

    return showRowMenu(context, [
      AppMenuItem(
        icon: AppIcons.playlistPlay,
        label: l10n.mixesPlayNext,
        onSelected: () => queue(playsNext: true),
      ),
      AppMenuItem(
        icon: AppIcons.queueMusic,
        label: l10n.mixesAddToEnd,
        onSelected: () => queue(playsNext: false),
      ),
      AppMenuItem(
        icon: AppIcons.delete,
        label: l10n.deleteFromPhone,
        onSelected: () {
          if (context.mounted) deleteSongs(context, [song.id], place: place);
        },
      ),
    ]);
  }
}
